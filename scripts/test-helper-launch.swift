// SPDX-License-Identifier: GPL-3.0-or-later
// Check the product picker without entering setup or opening a Bluetooth session.
import AppKit

struct LaunchFailure: LocalizedError {
    let errorDescription: String?
    init(_ message: String) { errorDescription = message }
}

func visiblePicker(_ pid: pid_t) -> CGRect? {
    let screens = NSScreen.screens.compactMap { screen -> CGRect? in
        guard let id = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber else { return nil }
        return CGDisplayBounds(id.uint32Value)
    }
    let windows = CGWindowListCopyWindowInfo(.optionOnScreenOnly, kCGNullWindowID) as? [[String: Any]] ?? []
    for window in windows {
        guard window[kCGWindowOwnerPID as String] as? Int32 == pid,
              let bounds = window[kCGWindowBounds as String] as? NSDictionary,
              let frame = CGRect(dictionaryRepresentation: bounds) else { continue }
        if screens.contains(where: { screen in
            let visible = screen.intersection(frame)
            return visible.width >= 470 && visible.height >= 500
        }) { return frame }
    }
    return nil
}

func checkPicker(_ app: URL) throws {
    let identity = "local.heybuds.helper"
    guard Bundle(url: app)?.bundleIdentifier == identity else { throw LaunchFailure("Unexpected app identity") }
    guard NSRunningApplication.runningApplications(withBundleIdentifier: identity).isEmpty else {
        throw LaunchFailure("Another Helper instance is running")
    }
    let child = Process()
    child.executableURL = app.appendingPathComponent("Contents/MacOS/HeyBudsHelper")
    try child.run()
    defer {
        if child.isRunning {
            child.terminate()
            child.waitUntilExit()
        }
    }
    let deadline = Date().addingTimeInterval(25)
    var stable = 0
    var previous: CGRect?
    while child.isRunning && Date() < deadline {
        RunLoop.current.run(until: Date().addingTimeInterval(0.25))
        let pid = child.processIdentifier
        guard let instance = NSRunningApplication(processIdentifier: pid),
              instance.isFinishedLaunching, instance.bundleIdentifier == identity,
              let frame = visiblePicker(pid) else {
            stable = 0
            continue
        }
        stable = frame == previous ? stable + 1 : 1
        previous = frame
        if stable >= 9 {
            print("Verified Helper launch and visible window for two seconds on \(ProcessInfo.processInfo.operatingSystemVersionString).")
            return
        }
    }
    throw LaunchFailure("Helper did not keep a visible setup window")
}

do {
    guard CommandLine.arguments.count == 2 else { throw LaunchFailure("Expected the path to HeySound Helper.app") }
    try checkPicker(URL(fileURLWithPath: CommandLine.arguments[1]))
} catch {
    print("Launch check failed. \(error.localizedDescription)")
    exit(1)
}
