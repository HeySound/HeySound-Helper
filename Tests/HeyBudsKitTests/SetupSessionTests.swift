@testable import HeyBudsKit
import Foundation
import Testing
import HeyBudsBluetooth
import HeyBudsProtocol

@MainActor private final class Latch {
    var continuation:CheckedContinuation<Void,Never>?
    var entered:Bool { continuation != nil }
    func wait() async { await withCheckedContinuation { continuation=$0 } }
    func release() { let c=continuation;continuation=nil;c?.resume() }
}

@MainActor private final class AppRadio:EarbudTransport {
    var onEvent:((TransportEvent)->Void)?
    let label="App lifecycle mock"
    var active=false
    var lastCommand:UInt16?
    var delayBattery:Latch?
    var delayNoise:Latch?
    var noiseWrites=0
    var noiseMask:UInt8=8
    var dual: UInt8?
    var dualWrites = 0
    func open() async throws { active=true }
    func close() { active=false }
    func send(_ bytes:Data) async throws {
        guard active else { throw ProtocolError.disconnected }
        var codec=OPOFrameCodec()
        for frame in codec.feed(bytes) {
            lastCommand=frame.command
            if frame.command == Command.battery,let delayBattery { await delayBattery.wait() }
            if frame.command == Command.setNoise {
                noiseWrites += 1
                if let delayNoise { await delayNoise.wait() }
            }
            guard active else { throw ProtocolError.disconnected }
            let payload:[UInt8]
            switch frame.command {
            case Command.capabilities:payload=[0]+Array(repeating:255,count:9)
            case Command.product:payload=[0,0x10,0xC4,6]
            case Command.battery:payload=[0,1,1,70]
            case Command.noise:payload=[0,1,1,noiseMask,0]
            case Command.switches: payload = dual.map { [0, 1, 0x11, $0] } ?? [0]
            case Command.setSwitch where dual != nil && frame.payload.count == 2 && frame.payload[0] == 0x11:
                dualWrites += 1
                dual = frame.payload[1]
                payload = [0]
            default:payload=[0]
            }
            onEvent?(.data(try OPOFrameCodec.encode(OPOFrame(command:frame.command | 0x8000,sequence:frame.sequence,payload:payload))))
        }
    }
}

@MainActor private func eventually(_ predicate:() -> Bool) async throws {
    let until=Date().addingTimeInterval(3)
    while !predicate(),Date() < until { try await Task.sleep(for:.milliseconds(1)) }
    try #require(predicate())
}

@MainActor private final class AppFixture {
    let suite="HeyBuds-lifecycle-tests-"+UUID().uuidString
    let defaults:UserDefaults
    var app:AppModel!
    var radios:[AppRadio]=[]
    let retry=Latch()
    let devices=[DeviceCandidate(id:"fixture-a",name:"OPPO Enco Air5 Pro",audioConnected:true,classicAddress:nil,family:.oppo),
                 DeviceCandidate(id:"fixture-b",name:"OPPO Enco Air5 Pro",audioConnected:true,classicAddress:nil,family:.oppo)]
    init(discover:((ModelCatalog) async -> [DeviceCandidate])?=nil, connectionError:Error?=nil, volume:SystemAudio.VolumeService?=nil,
         configure:(inout AppServices) -> Void = { _ in }) throws {
        defaults=try #require(UserDefaults(suiteName:suite))
        defaults.set(false,forKey:"autoReconnect")
        defaults.set(false,forKey:"notifyLow")
        var services=AppServices()
        services.monitor=nil
        services.observeOutputs=nil
        if let volume { services.volume=volume }
        services.discover=discover ?? { [devices] _ in devices }
        services.hasCompetitor={ false }
        services.openAudio={ _ in Issue.record("Unexpected real audio connection") }
        services.closeAudio={ _ in Issue.record("Unexpected real audio disconnect") }
        services.delay={ [retry] _ in await retry.wait() }
        services.makeSession={ [weak self] device,family,_,override,catalog in
            if let connectionError { throw connectionError }
            let radio=AppRadio();self?.radios.append(radio)
            return DeviceSession(transport:radio,name:device.name,catalog:catalog,overrideID:override,family:family)
        }
        configure(&services)
        app=AppModel(catalog:try ModelCatalog(),defaults:defaults,services:services)
        app.candidates=devices;app.selectedID=devices[0].id
    }
    func open() async throws {
        app.connect()
        try await eventually { self.app.ready && self.radios.last?.lastCommand == Command.gestures }
    }
    func cleanup() {
        app.stop();retry.release()
        for radio in radios { radio.delayBattery?.release(); radio.delayNoise?.release() }
        defaults.removePersistentDomain(forName:suite)
    }
}

@Test @MainActor func oldOperationCannotFinishOrOverwriteNewDeviceOperation() async throws {
    let f=try AppFixture();defer { f.cleanup() };try await f.open()
    let old=Latch(),current=Latch()
    f.app.perform { _ in await old.wait();throw ProtocolError.rejected(1) }
    try await eventually { old.entered }
    f.app.select("fixture-b")
    try await eventually { f.app.ready && f.radios.last?.lastCommand == Command.gestures }
    f.app.perform { _ in await current.wait();return .confirmed }
    try await eventually { current.entered }
    old.release()
    for _ in 0..<30 { await Task.yield() }
    #expect(f.app.operationBusy && f.app.error == nil && f.app.notice == nil)
    current.release();try await eventually { !f.app.operationBusy }
    #expect(f.app.notice != nil)
}

@Test @MainActor func oldRefreshCannotClearNewSessionBusyState() async throws {
    let f=try AppFixture();defer { f.cleanup() };try await f.open()
    let old=Latch(),current=Latch()
    f.radios[0].delayBattery=old
    f.app.performRefresh();try await eventually { old.entered }
    f.app.select("fixture-b")
    try await eventually { f.app.ready && f.radios.last?.lastCommand == Command.gestures }
    f.app.perform { _ in await current.wait();return .confirmed }
    try await eventually { current.entered }
    old.release()
    for _ in 0..<30 { await Task.yield() }
    #expect(f.app.operationBusy)
    current.release();try await eventually { !f.app.operationBusy }
}

@Test @MainActor func lateReconnectCannotReplaceHealthyNewSession() async throws {
    let f=try AppFixture();defer { f.cleanup() };try await f.open();f.app.autoReconnect=true
    // Let the connection task finish initialization before simulating link loss.
    for _ in 0..<30 { await Task.yield() }
    f.radios[0].onEvent?(.closed(nil))
    try await eventually { f.retry.entered }
    try await f.open()
    let count=f.radios.count,identity=f.app.sessionID
    f.retry.release()
    for _ in 0..<30 { await Task.yield() }
    #expect(f.app.ready && f.radios.count == count && f.app.sessionID == identity)
}

@Test @MainActor func wakeDiscardsDiscoveryStartedBeforeSleep() async throws {
    let old=Latch(),fresh=Latch()
    let before=DeviceCandidate(id:"before",name:"OPPO Enco Air5 Pro",audioConnected:true,classicAddress:nil,family:.oppo)
    let after=DeviceCandidate(id:"after",name:"OPPO Enco Air5 Pro",audioConnected:true,classicAddress:nil,family:.oppo)
    var scans=0,announced:[String]=[]
    let f=try AppFixture(discover:{ _ in
        scans += 1
        switch scans {
        case 1: await old.wait(); return [before]
        case 2: await fresh.wait(); return [after]
        default: Issue.record("Concurrent callers should share the wake scan"); return []
        }
    })
    defer { f.cleanup();old.release();fresh.release() }
    f.app.onDeviceConnected={ announced.append($0.id) }
    let first=Task { await f.app.rescan() }
    try await eventually { old.entered }
    f.app.willSleep()
    f.app.wake()
    try await eventually { fresh.entered }
    old.release()
    _=await first.value
    #expect(announced.isEmpty && f.app.knownConnectedDevices.isEmpty)

    var joined=false
    let concurrent=Task { joined=true;await f.app.rescan() }
    try await eventually { joined }
    fresh.release()
    await concurrent.value
    #expect(scans == 2 && f.app.selectedID == after.id && announced == [after.id])
}

@Test @MainActor func sleepingAndStoppedAppSkipDiscovery() async throws {
    var scans=0
    let f=try AppFixture(discover:{ _ in scans += 1;return [] })
    defer { f.cleanup() }
    f.app.willSleep()
    await f.app.rescan()
    #expect(scans == 0)
    f.app.wake()
    f.app.stop()
    await f.app.rescan()
    #expect(scans == 0)
}

@Test @MainActor func storedCrossFamilyOverrideShowsWarningAndDoesNotRouteConnection() async throws {
    let f=try AppFixture();defer { f.cleanup() }
    f.defaults.set("huawei:FreeBudsPro3",forKey:"model.fixture-a")
    #expect(f.app.overrideID == nil && f.app.overrideWarning != nil && f.app.connectionFamily == .oppo)
    #expect(f.app.overrideModels.allSatisfy { $0.family == .oppo })
    try await f.open()
    #expect(f.app.session?.model?.family == .oppo)
    f.app.overrideID="06EC10"
    try await eventually { f.app.ready && f.app.session?.model?.id == "06EC10" }
    #expect(f.app.overrideWarning == nil)
    f.app.overrideID="huawei:FreeBudsPro3"
    #expect(f.app.overrideID == "06EC10" && f.app.error != nil)
}

@Test @MainActor func discoveryPrefersConnectedControlsAndKeepsAnExplicitAudioSelection() async throws {
    let audio=DeviceCandidate(id:"audio",name:"My speaker",audioConnected:true,classicAddress:nil,systemAudioOnly:true)
    let supported=DeviceCandidate(id:"buds",name:"Galaxy Buds4 Pro",audioConnected:true,classicAddress:nil,family:.samsung)
    let f=try AppFixture(discover:{ _ in [audio,supported] }); defer { f.cleanup() }
    await f.app.rescan()
    #expect(f.app.selectedID == supported.id)
    f.app.select(audio.id); await f.app.rescan()
    #expect(f.app.selectedID == audio.id && f.radios.isEmpty)
}

@Test @MainActor func serviceFamilyTakesPrecedenceOverNicknameInDeviceInfo() throws {
    let f=try AppFixture();defer { f.cleanup() }
    f.app.candidates=[DeviceCandidate(id:"fixture-a",name:"FreeBuds Pro 3",audioConnected:true,classicAddress:nil,family:.oppo)]
    #expect(f.app.title == "FreeBuds Pro 3")
    #expect(f.app.connectionFamily == .oppo && f.app.model == nil)
}

@Test @MainActor func connectionFailuresKeepOnlyBoundedRedactedHistory() async throws {
    let detail="headset-fixture-label"
    let error=NSError(domain:"SimulatedBluetooth",code:7,userInfo:[NSLocalizedDescriptionKey:detail])
    let f=try AppFixture(connectionError:error);defer { f.cleanup() }
    for _ in 0..<45 {
        f.app.connect()
        try await eventually { !f.app.connecting }
    }
    let snapshot=f.app.diagnosticSnapshot()
    let history=try #require(snapshot["events"] as? [String])
    #expect(history.count == 80)
    #expect(history.allSatisfy { $0.hasSuffix("connection failed (7)") })
    let json=try JSONSerialization.data(withJSONObject:snapshot)
    #expect(!String(decoding:json,as:UTF8.self).contains(detail))
    #expect(f.app.error?.contains(detail) == true)
}

@Test @MainActor func xiaomiExplicitModelsCannotBeSelectedAsOverridesForAnotherDevice() throws {
    let f=try AppFixture();defer { f.cleanup() }
    f.app.candidates=[DeviceCandidate(id:"fixture-a",name:"Redmi Buds 8 Pro",audioConnected:true,classicAddress:nil,family:.xiaomi)]
    f.defaults.set("xiaomi:basicS",forKey:"model.fixture-a")
    #expect(f.app.modelOverrideAllowed == false && f.app.overrideModels.isEmpty && f.app.overrideID == nil && f.app.overrideWarning == nil)
    #expect(f.app.model?.id == "xiaomi:redmi8pro")
    f.app.candidates=[DeviceCandidate(id:"fixture-a",name:"Redmi Buds legacy",audioConnected:true,classicAddress:nil,family:.xiaomi)]
    #expect(f.app.modelOverrideAllowed == true && f.app.overrideModels.map(\.id) == ["xiaomi:family"])
}

@Test @MainActor func noiseSelectionFollowsReadbackAndIgnoresDuplicateClicks() async throws {
    let f=try AppFixture()
    defer { f.cleanup() }
    try await f.open()
    let radio=try #require(f.radios.first)
    try #require(f.app.state.noise == .off)
    f.app.selectNoise(.off)
    #expect(!f.app.operationBusy)
    let delay=Latch()
    radio.delayNoise=delay
    f.app.selectNoise(.deep)
    f.app.selectNoise(.smart)
    try await eventually { delay.entered }
    #expect(radio.noiseWrites == 1 && f.app.pendingNoise == .deep && f.app.state.noise == .off)
    delay.release()
    try await eventually { !f.app.operationBusy }
    #expect(f.app.state.noise == .off && f.app.error != nil && f.app.pendingNoise == nil)
    radio.delayNoise=nil
    radio.noiseMask=16
    f.app.selectNoise(.deep)
    try await eventually { !f.app.operationBusy }
    #expect(radio.noiseWrites == 2 && f.app.state.noise == .deep && f.app.error == nil)
}

@Test @MainActor func guidedNoiseCheckRequiresTwoManualStatesAndTwoConfirmedWrites() async throws {
    let f = try AppFixture()
    defer { f.cleanup() }
    try await f.open()
    let radio = try #require(f.radios.first)
    let check = NoiseCheck(device: f.devices[0], app: f.app)
    check.test()
    #expect(check.reading == .off && radio.noiseWrites == 0)
    check.recordManualMode()
    radio.noiseMask = 16
    f.app.performRefresh()
    try await eventually { !f.app.operationBusy }
    check.recordManualMode()
    #expect(check.report.targetReading == .off && check.report.originalReading == .deep)
    #expect(check.testTarget == .off && radio.noiseWrites == 0)
    radio.noiseMask = 8
    check.test()
    check.test()
    try await eventually { !f.app.operationBusy }
    #expect(radio.noiseWrites == 1 && check.testTarget == .deep && check.report.stage == .restoreOriginal)
    radio.noiseMask = 16
    check.test()
    try await eventually { !f.app.operationBusy }
    #expect(check.report.stage == .verified && check.reading == .deep && radio.noiseWrites == 2)
    check.test()
    #expect(check.testTarget == nil && !f.app.operationBusy)
}

@Test @MainActor func guidedNoiseCheckDoesNotTreatAnAckOrUnchangedModeAsSuccess() async throws {
    let f = try AppFixture()
    defer { f.cleanup() }
    try await f.open()
    let radio = try #require(f.radios.first)
    let stuck = NoiseCheck(device: f.devices[0], app: f.app)
    stuck.recordManualMode()
    stuck.recordManualMode()
    stuck.test()
    #expect(stuck.report.stage == .unmatched && radio.noiseWrites == 0)
    let check = NoiseCheck(device: f.devices[0], app: f.app)
    check.recordManualMode()
    radio.noiseMask = 16
    f.app.performRefresh()
    try await eventually { !f.app.operationBusy }
    check.recordManualMode()
    check.test()
    try await eventually { !f.app.operationBusy }
    #expect(check.report.stage == .changeFailed && check.testTarget == nil && radio.noiseWrites == 1)
}

@Test @MainActor func guidedNoiseCheckIsBoundToTheOriginalSession() async throws {
    let f = try AppFixture()
    defer { f.cleanup() }
    try await f.open()
    let radio = try #require(f.radios.first)
    let check = NoiseCheck(device: f.devices[0], app: f.app)
    check.recordManualMode()
    radio.noiseMask = 16
    f.app.performRefresh()
    try await eventually { !f.app.operationBusy }
    check.recordManualMode()
    try #require(check.testTarget == .off)
    f.app.select(f.devices[1].id)
    try await eventually { f.app.ready }
    check.test()
    #expect(!check.current && check.reading == nil && check.testTarget == nil)
    #expect(f.radios.allSatisfy { $0.noiseWrites == 0 })
}

@Test @MainActor func selectingTheSameModelPreservesTheControlSession() async throws {
    let f=try AppFixture()
    defer { f.cleanup() }
    f.app.overrideID="06C410"
    try await f.open()
    let session=f.app.sessionID
    f.app.overrideID="06C410"
    #expect(f.app.ready && f.app.sessionID == session && f.radios.count == 1)
}

@MainActor @Test func helperBuiltInDualAndTransparencyRequireFreshRoundTrips() async throws {
    let f = try AppFixture()
    let directory = FileManager.default.temporaryDirectory.appending(path:UUID().uuidString)
    defer { f.cleanup(); try? FileManager.default.removeItem(at: directory) }
    let device = DeviceCandidate(id:"a",name:"OPPO Enco Air5 Pro",audioConnected:true,
                                 classicAddress:String(repeating:"62",count:6),family:.oppo)
    let radio = AppRadio()
    radio.dual = 1
    var services = AppServices()
    services.hasLegacyController = { false }
    services.hasCompetitor = { false }
    services.discover = { _ in [device] }
    services.monitor = nil
    services.observeOutputs = nil
    services.makeSession = { item,family,_,_,catalog in
        DeviceSession(transport:radio,name:item.name,catalog:catalog,family:family)
    }
    func make() -> AppModel {
        AppModel(catalog:f.app.catalog,defaults:f.defaults,services:services,role:.helper,sharedDirectory:directory)
    }
    let app = make()
    defer { app.stop() }
    _ = await app.rescan()
    let flow = SetupFlow(app:app)
    flow.start()
    try await eventually { app.ready && radio.lastCommand == Command.gestures }
    #expect(app.builtInDual == true && radio.dualWrites == 0)
    app.checkDual(from: true, restoring: true) { #expect(!$0) }
    #expect(!app.operationBusy && radio.dualWrites == 0)
    app.checkDual(from: true, restoring: false) { #expect($0) }
    try await eventually { !app.operationBusy }
    #expect(radio.dual == 0 && app.pendingRestorations == [.dual])
    #expect(app.setupResults.results["multipoint"] == "stopped")
    app.checkDual(from: false, restoring: true) { #expect($0) }
    try await eventually { !app.operationBusy }
    #expect(radio.dualWrites == 2 && radio.dual == 1 && app.pendingRestorations.isEmpty)
    #expect(app.setupResults.results["multipoint"] == "passed")
    let check = NoiseCheck(device: device, app: app, first: .off, second: .transparency)
    check.recordManualMode()
    radio.noiseMask = 4
    app.performRefresh()
    try await eventually { !app.operationBusy }
    check.recordManualMode()
    #expect(check.testTarget == .off)
    radio.noiseMask = 8
    check.test()
    try await eventually { !app.operationBusy }
    #expect(check.testTarget == .transparency && app.pendingRestorations == [.listening])
    radio.noiseMask = 4
    check.test()
    try await eventually { !app.operationBusy }
    #expect(check.report.stage == .verified && app.pendingRestorations.isEmpty)
    #expect(app.setupResults.results == ["connection":"passed", "multipoint":"passed", "off":"passed", "transparency":"passed"])
    flow.stop()
}

@MainActor @Test func helperNoiseRecoverySurvivesStopSleepAndRestartWithoutWriting() async throws {
    let f = try AppFixture()
    let directory = FileManager.default.temporaryDirectory.appending(path:UUID().uuidString)
    defer { f.cleanup(); try? FileManager.default.removeItem(at: directory) }
    let device = DeviceCandidate(id:"a",name:"OPPO Enco Air5 Pro",audioConnected:true,
                                 classicAddress:String(repeating:"62",count:6),family:.oppo)
    let radio = AppRadio()
    var services = AppServices()
    services.hasLegacyController = { false }
    services.hasCompetitor = { false }
    services.discover = { _ in [device] }
    services.monitor = nil
    services.observeOutputs = nil
    services.makeSession = { item,family,_,_,catalog in
        DeviceSession(transport:radio,name:item.name,catalog:catalog,family:family)
    }
    func make() -> AppModel {
        AppModel(catalog:f.app.catalog,defaults:f.defaults,services:services,role:.helper,sharedDirectory:directory)
    }
    let app = make()
    defer { app.stop() }
    _ = await app.rescan()
    let flow = SetupFlow(app:app)
    flow.start()
    try await eventually { app.ready && radio.lastCommand == Command.gestures }
    let check = NoiseCheck(device:device,app:app)
    check.recordManualMode()
    radio.noiseMask = 16
    app.performRefresh()
    try await eventually { !app.operationBusy }
    check.recordManualMode()
    radio.noiseMask = 8
    check.test()
    try await eventually { !app.operationBusy }
    #expect(check.report.stage == .restoreOriginal && app.pendingRestorations == [.listening])
    flow.stop()
    #expect(flow.warning != nil)
    app.willSleep()
    app.stop()
    let revived = make()
    defer { revived.stop() }
    _ = await revived.rescan()
    #expect(revived.pendingRestorations == [.listening])
    #expect(await revived.beginSetup(device))
    revived.acknowledgeRecovery(.listening,device:device)
    #expect(revived.pendingRestorations.isEmpty && radio.noiseWrites == 1)
}

@MainActor @Test func setupHandoffNeverTransfersSuspendedConnectionToNewSelection() async throws {
    let f = try AppFixture()
    let directory = FileManager.default.temporaryDirectory.appending(path:UUID().uuidString)
    defer { f.cleanup(); try? FileManager.default.removeItem(at:directory) }
    let first = DeviceCandidate(id:"a",name:"OPPO Enco Air5 Pro",audioConnected:true,
                                classicAddress:String(repeating:"63",count:6),family:.oppo)
    let other = DeviceCandidate(id:"b",name:first.name,audioConnected:true,
                                classicAddress:String(repeating:"64",count:6),family:.oppo)
    var devices = [first]
    var opened = [String]()
    var services = AppServices()
    services.hasCompetitor = { false }
    services.discover = { _ in devices }
    services.monitor = nil
    services.observeOutputs = nil
    services.makeSession = { item,family,_,_,catalog in
        opened.append(item.id)
        return DeviceSession(transport:AppRadio(),name:item.name,catalog:catalog,family:family)
    }
    let menu = AppModel(catalog:f.app.catalog,defaults:f.defaults,services:services,sharedDirectory:directory)
    defer { menu.stop() }
    _ = await menu.rescan()
    menu.connect()
    try await eventually { menu.ready }
    #expect(!menu.autoReconnect)
    var setup = SessionLease(.setup,directory:directory)
    try #require(setup != nil)
    menu.updateHandoff()
    #expect(menu.pausedForSetup && !menu.ready)
    devices = [other]
    _ = await menu.rescan()
    #expect(menu.selectedID == other.id)
    setup = nil
    menu.updateHandoff()
    _ = await menu.rescan()
    try await Task.sleep(for:.milliseconds(50))
    #expect(!menu.pausedForSetup && !menu.ready && opened == [first.id])
}

@MainActor @Test func helperUsesMainVisibilityPreferencesOnEveryScan() async throws {
    let f = try AppFixture()
    let suite = UUID().uuidString
    let shared = try #require(UserDefaults(suiteName:suite))
    defer { f.cleanup(); shared.removePersistentDomain(forName:suite) }
    let visible = f.devices[0]
    var hidden = f.devices[1]
    hidden.visibility = .unknown
    var services = AppServices()
    services.discover = { _ in [visible,hidden] }
    services.monitor = nil
    services.observeOutputs = nil
    shared.set([visible.id],forKey:"manualExclude")
    shared.set([hidden.id],forKey:"manualInclude")
    let helper = AppModel(catalog:f.app.catalog,defaults:f.defaults,services:services,role:.helper,profileDefaults:shared)
    defer { helper.stop() }
    _ = await helper.rescan()
    #expect(helper.candidates.map(\.id) == [hidden.id])
    #expect(helper.candidate?.automaticallyVisible == false)
    shared.removeObject(forKey:"manualExclude")
    shared.removeObject(forKey:"manualInclude")
    _ = await helper.rescan()
    #expect(helper.candidates.map(\.id) == [visible.id])
}
