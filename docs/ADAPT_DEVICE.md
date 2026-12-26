# 用 HeySound Helper 适配耳机或音箱

[English](#english) · [首页](../README.md) · [耳机型号清单](https://github.com/HeySound/HeyBuds/blob/v2.0/docs/SUPPORTED_DEVICES.md) · [音箱说明](https://github.com/HeySound/HeySpeaker/blob/v0.3/README.md)

## 安装与版本

在搭载 Apple 芯片、运行 macOS 26 或更新版本的 Mac 上[下载 HeySound Helper 1.0](https://github.com/HeySound/HeySound-Helper/releases/download/v1.0/HeySoundHelper-arm64.dmg)。先退出旧版助手，再打开 DMG，将应用拖入「应用程序」并启动。原先保存在这台 Mac 上的耳机配置可继续使用。如果已从 HeyBuds 发布页安装同一版助手，无需重复安装。

选择「蓝牙耳机」时，助手会在 [HeyBuds](https://github.com/HeySound/HeyBuds/releases) 核对 2.0 正式版和内置适配配置。选择「蓝牙音箱」时，它会在 [HeySpeaker](https://github.com/HeySound/HeySpeaker/releases) 核对 0.3。只检查所选产品，检查时不会上传设备信息。

助手需要联网核对该产品的最新正式版。离线或请求受限时请稍后重试。若只有测试版，或最新版安装包、配置不匹配，助手会暂停适配。请等待对应正式版或查看[助手更新](https://github.com/HeySound/HeySound-Helper/releases)。

## 耳机连接测试

1. 在 macOS 蓝牙设置中连接耳机，在 HeySound Helper 选择「蓝牙耳机」，允许蓝牙访问。若附近有同名设备，先断开其他同名设备。
2. 在左上角选择这副耳机，点「测试连接」。Helper 会读取可用状态。此时不会切换听音模式。测试期间 HeyBuds 暂停控制，音频连接保持不变。
3. 展开「蓝牙状态」查看电量、固件和可读取的设置。若要继续查找，点「检查其他蓝牙服务」。已有内置支持的型号可以核对现有功能，测试不会覆盖内置适配。

## 添加控制

- **降噪、通透与关闭**　用耳机按键或官方 App 切到关闭，在 Helper 选中「关闭」并记录。再切到降噪，选中「降噪」并记录。没有关闭档时可改用通透。Helper 需要读到两种不同的模式。
- **测试与恢复**　点「测试切到关闭」等提示按钮，听一下实际效果，再点「恢复到…」。两步都会改变耳机设置。只有切换和恢复后的读数均与预期一致，才会保存这一对模式。点「继续添加通透」可再验证第三个模式。
- **双设备连接**　看到这项时，可点「读取开关」后测试切换并恢复，也可以点「跳过此项」。关闭双连可能断开另一台设备，恢复后可能需要手动重连。
- **其他设置**　根据设备响应，可测试部分 EQ、空间音频或游戏模式等。测试静音前请暂停播放。

**随时可以点「停止适配」。** 通过的项目已逐项保存在这台 Mac 上。回到 HeyBuds，选中同一副耳机即可使用。以后打开 Helper 还能继续验证或移除配置。如果在切换后、恢复前停止，请用耳机按键或官方 App 手动恢复，再在 Helper 核对并清除提醒。未完成的项目不会启用。

<details>
<summary>查看模拟耳机的验证结果示例</summary>

<p align="center"><img src="images/helper-zh.png" width="450" alt="模拟耳机已通过关闭和深度降噪验证，通透仍可继续添加"></p>

上图使用模拟耳机。打勾的「关闭」和「降噪」已保存，通透还可以继续添加。

</details>

## 耳机可测试的范围

选择「测试连接」后，以助手实际读到的项目为准。电量、固件等状态只供查看。下表列出助手可以尝试的功能，具体型号仍需逐项验证。

| 设备提供的服务 | 可尝试的功能 |
| --- | --- |
| OPOv1（经典蓝牙或低功耗蓝牙） | 电量、佩戴、固件、编解码器、听音模式、EQ、空间音频。部分耳机还支持佩戴检测、游戏模式、人声增强、双连、自动接听或长续航 |
| vivo GAIA 4 | 电量、佩戴、固件、听音模式、佩戴检测、游戏模式、部分 EQ 预设和空间音频 |
| 漫步者专用服务 | 电量、降噪与通透 |
| Google Maestro | 电量、固件、听音模式和部分 EQ 预设 |
| JBL Protocol 3 低功耗蓝牙 | 降噪与通透 |
| 标准蓝牙电量或音量服务 | 单一电量读数或输出静音 |
| Fast Pair 消息流 | 仅读取设备报告的电量、固件和听音模式 |

## 只能看到部分功能时

普通音频连接无法提供厂商控制指令。需要设备提供[可识别的服务](https://github.com/HeySound/HeyBuds/blob/v2.0/docs/COMPATIBILITY.md#本机适配)和对应状态。若手机 App 占用连接，可先关闭它，再重新测试。BLE 适配需要系统已连接且可以唯一识别的外设。每副耳机保留一套控制协议，切换查看其他服务时会保留原配置，只有确认替换才会覆盖。固件或身份信息变化后可能需要重新验证。

**系统电量**　如果首页提供「系统电量」，可单独核对 macOS 提供的电量。先对照首次读数，在蓝牙设置里断开这台设备并保留配对，等提示后再连接。核对重连读数，确认启用后，主面板只显示两次都读到的电量项。

## 音箱适配

先退出 HeySpeaker 及手机控制应用，暂停播放。进入「蓝牙音箱」，分别测试 Mac 输出和音箱硬件控制。连接通过后再点「测试」，等待助手回读并恢复，期间请勿手动调节。

- **Mac 输出**　将蓝牙音箱设为默认输出，点「检查当前蓝牙输出与音量」。如果驱动允许调节，助手会短暂降低约 6 个百分点再恢复。音量低于 10% 时跳过。
- **硬件控制（实验性）**　选择型号，等待扫描结束，再选择音箱。同名设备无法区分时，请断开或关闭其他同名设备并重新扫描。EDIFIER M60 可检查背光计时与输入源，M90 可检查输入源。Klipsch ProMedia Lumina 2.1 仅在识别到型号 1073451、固件 1.0.1 及完整控制服务时检查灯光与输入源。切换输入可能中断播放或播放其他来源。
- **保存结果**　可逐项跳过。点「完成并保存」或「停止并保存」。测试中停止时，助手会先尝试恢复。恢复未确认时请在音箱或 Mac 上核对。重新打开 HeySpeaker 0.3，在「适配与反馈」中查看本机记录、预览报告并选择私下发送或导出。HeySpeaker 不自动发送。控制音箱时仍需重新核对设备。

## 结果与隐私

完成或停止后，先在本机保存结果。可选「仅保存在本机」、在访达中查看或导出 JSON。若保存失败，请检查可用空间和权限，再点「重试保存」。预览只显示产品与助手版本、公开型号、可确认的耳机固件版本号和功能验证结果。未识别的设备只显示类别，不附固件。设备地址、蓝牙昵称、序列号、日志和健康数据不会进入报告。

选择「私下发送」无需登录，报告通过 Cloudflare 交给维护者的 GitHub 私有仓库。默认不自动发送。主动勾选记住并成功提交后，后续报告发送前仍可点「这次不发送」，在助手首页可关闭自动发送。若未能确认送达，报告保留在本机，不会自动转为公开提交。另可选择邮件草稿并填写收件人，或确认打开对应产品的公开 GitHub Issue 草稿。后者会将预览内容交给 GitHub，提交 Issue 后所有人可见。

## English

[English home](../README_EN.md) · [Headphone catalog](https://github.com/HeySound/HeyBuds/blob/v2.0/docs/SUPPORTED_DEVICES.md) · [Speaker guide](https://github.com/HeySound/HeySpeaker/blob/v0.3/README_EN.md)

### Installation and versions

[Download HeySound Helper 1.0](https://github.com/HeySound/HeySound-Helper/releases/download/v1.0/HeySoundHelper-arm64.dmg) on an Apple silicon Mac running macOS 26 or later. Quit any older copy of the helper. Open the DMG, drag the app to Applications and launch it. Existing headphone profiles on this Mac remain available. If you installed the same version from the HeyBuds release page, you can keep using it.

Choose **Bluetooth headphones** to check [HeyBuds](https://github.com/HeySound/HeyBuds/releases) 2.0 or **Bluetooth speakers** to check [HeySpeaker](https://github.com/HeySound/HeySpeaker/releases) 0.3. Helper checks only the selected product’s latest stable release and its bundled setup profile. This online check sends no device information.

If offline or temporarily rate-limited, try again later. Setup pauses if only a prerelease exists or if the latest package or profile does not match. Wait for the corresponding stable release or [check for a Helper update](https://github.com/HeySound/HeySound-Helper/releases).

### Test the headphone connection

1. Connect your headphones in Bluetooth Settings. Choose **Bluetooth headphones** in HeySound Helper and grant Bluetooth access. Disconnect other devices with the same name.
2. Select the headphones at the top left and click **Test connection**. The first check reads status without changing listening modes. HeyBuds pauses its controls while Helper is testing. Audio stays connected.
3. Expand **Bluetooth status** to inspect battery, firmware and reported settings or select **Check other Bluetooth services**. For supported models, testing preserves built-in controls.

### Add controls

- **Noise control**. Choose Off on the headphones or in the manufacturer’s app. Select Off in Helper and record it. Switch to ANC, select ANC and record again. If your headphones lack Off, use Transparency. You need two distinct readings.
- **Test and restore**. Follow the prompt to test the first mode, listen for the change, then restore the second. Both actions change the headphones. Helper saves the pair after verifying both changes. Choose **Add transparency** to test a third mode.
- **Dual connection**. If available, choose **Read switch**, test it and restore it, or click **Skip**. Turning it off may disconnect your other device. You may need to reconnect it manually.
- **Other settings**. Some headphones report EQ, spatial audio or gaming controls. Pause playback before testing mute.

**Stop setup** at any time. Verified features are saved individually on this Mac. Select the same headphones in HeyBuds to use them. Return to Helper to add or remove controls. If you stop after a change but before restoration, restore the original setting on your headphones or in the manufacturer’s app, then confirm in Helper to clear the reminder. Unfinished controls stay disabled.

<details>
<summary>View sample results for simulated headphones</summary>

<p align="center"><img src="images/helper-en.png" width="450" alt="Off and High ANC verified on a simulated headset. Transparency is still available to test."></p>

The example uses simulated headphones. Off and High ANC are saved. Transparency can still be added.

</details>

### Available headphone tests

After **Test connection**, check which items Helper can read. Battery and firmware are read-only. The table lists possible tests. Verify each feature on your own model.

| Service reported by the device | Available checks |
| --- | --- |
| OPOv1 over Classic Bluetooth or Bluetooth Low Energy | Battery, wear state, firmware, codec, listening modes, EQ and spatial audio. Some models also offer wear detection, gaming mode, voice enhancement, dual connection, auto-answer or extended battery life |
| vivo GAIA 4 | Battery, wear state, firmware, listening modes, wear detection, gaming mode, selected EQ presets and spatial audio |
| EDIFIER proprietary service | Battery, ANC and Transparency |
| Google Maestro | Battery, firmware, listening modes and selected EQ presets |
| JBL Protocol 3 over Bluetooth Low Energy | ANC and Transparency |
| Standard Bluetooth battery or volume service | One battery reading or output mute |
| Fast Pair message stream | Read-only battery, firmware and listening mode when reported |

### If only some features appear

Controls require a [recognized service](https://github.com/HeySound/HeyBuds/blob/v2.0/docs/COMPATIBILITY.md#本机适配) with readable state. Close the phone app if it holds the connection. BLE setup requires a unique peripheral already connected to macOS. One control protocol is saved per device. Checking another service keeps your existing profile until you confirm replacement. Changes to device identity or firmware may require verification again.

**System battery**. When available, check the first readings against macOS. Disconnect in Bluetooth Settings, keep the device paired, then reconnect when prompted. Confirm both readings to enable fields reported twice.

### Speaker setup

Quit HeySpeaker and phone controllers, pause playback and choose **Bluetooth speakers**. Test Mac output and speaker controls separately. Once connected, select **Test** and wait while Helper checks the change and restores the setting. Avoid other controls during the test.

- **Mac output**. Set the Bluetooth speaker as your default output and choose **Check current Bluetooth output and volume**. If the driver supports volume changes, the test briefly lowers the volume by about six percentage points and restores it. It skips levels below 10%.
- **Experimental hardware controls**. Choose the model, wait for the scan to finish and select the speaker. If multiple devices share the same name, disconnect or turn off the others and scan again. Check input selection on EDIFIER M60 and M90, and backlight timing on M60. Klipsch ProMedia Lumina 2.1 requires model 1073451, firmware 1.0.1 and a complete control service for lighting and input tests. Changing inputs may interrupt playback or play another source.
- **Save results**. Skip individual tests or choose **Finish and save** or **Stop and save**. If a change is in progress, Helper attempts to restore the setting first. Check your speaker or Mac if restoration cannot be confirmed. Reopen HeySpeaker 0.3 and choose **Setup & feedback** to review, send privately or export saved results. HeySpeaker never submits automatically. It checks the speaker again before enabling controls.

### Results and privacy

Finishing or stopping saves a local report. Choose **Keep locally**, reveal it in Finder or export JSON. If saving fails, check storage and permissions, then choose **Retry saving**. The preview includes product and Helper versions, a public model, optional numeric headphone firmware and test outcomes. Unknown devices use a generic category without firmware. Reports exclude Bluetooth addresses, nicknames, serial numbers, logs and health data.

Private feedback goes through Cloudflare to the maintainer’s private GitHub repository. No account is required. Automatic sending is off by default. To enable it, opt in and select **Send privately**. After a successful submission you can still choose **Skip this report** before a future send or disable automatic sending on the home screen. If delivery fails, Helper keeps the report locally and never switches to a public channel. You can also draft an email and add a recipient, or open a prefilled public GitHub issue for the selected product. Opening that draft sends the preview to GitHub. Submitting the issue makes it public.
