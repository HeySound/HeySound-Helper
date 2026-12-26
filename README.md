<h1 align="center">HeySound Helper</h1>
<p align="center">在 Mac 上逐项验证蓝牙耳机和音箱的控制功能。</p>
<p align="center"><strong><a href="https://github.com/HeySound/HeySound-Helper/releases/download/v1.0/HeySoundHelper-arm64.dmg">下载 HeySound Helper 1.0</a></strong> · Apple 芯片 · macOS 26 及以上</p>
<p align="center"><a href="README_EN.md">English</a> · <a href="docs/ADAPT_DEVICE.md">适配指南</a> · <a href="https://github.com/HeySound/HeySound-Helper/releases">版本记录</a></p>

日常控制耳机用 [HeyBuds](https://github.com/HeySound/HeyBuds)，音箱用 [HeySpeaker](https://github.com/HeySound/HeySpeaker)。想确认某个开关能否在 Mac 上使用时，再单独安装 Helper。它会先读取设备状态，按设备实际提供的功能列出可测试项。

## 开始使用

1. 退出正在运行的旧版助手，打开 DMG，把 **HeySound Helper** 拖入「应用程序」后启动。已保存的耳机配置可以继续使用。
2. 选择「蓝牙耳机」或「蓝牙音箱」，联网核对所选产品的正式版和适配配置，按提示允许蓝牙访问。只需选择要测试的那一类设备。
3. 先测试连接。测试开关时会实际改变设置，请核对效果并按提示恢复。只有切换和恢复后的读数都符合预期，才算通过。可以跳过或停止，已验证的项目保留在本机。

| Helper 1.0 适用版本 | 可尝试的项目 | 在哪里查看结果 |
| --- | --- | --- |
| [HeyBuds 2.0](https://github.com/HeySound/HeyBuds/releases/tag/v2.0) | 电量、降噪、通透、关闭和双设备连接。部分耳机还提供 EQ、空间音频或游戏模式 | 在 HeyBuds 中选择同一副耳机，使用已验证的控制 |
| [HeySpeaker 0.3](https://github.com/HeySound/HeySpeaker/releases/tag/v0.3) | 检查当前蓝牙输出的音量。漫步者 M60、M90 和 Klipsch ProMedia Lumina 2.1 可按型号试用输入源或灯光测试 | 重新打开 HeySpeaker，在「适配与反馈」中查看本机记录 |

音箱测试前请暂停播放，退出 HeySpeaker 和手机控制应用。切换输入源可能中断播放或播放其他来源。**若提示恢复未确认，请立即在设备或 Mac 上检查原设置。** 功能取决于型号、固件及实际读数。[查看逐项操作和限制](docs/ADAPT_DEVICE.md)

<p align="center"><img src="docs/images/helper-zh.png" width="390" alt="模拟耳机的关闭和降噪已验证并保存，仍可继续添加通透"></p>
<p align="center"><sub>模拟耳机示例。已验证「关闭」和「降噪」，「通透」仍可继续测试。</sub></p>

## 保存与反馈

完成或停止后，结果先保存在这台 Mac 上。可以仅保留本机记录、导出 JSON，也可以预览后免登录私下反馈。报告只包含公开型号或设备类别、软件版本、可确认的耳机固件版本和验证结果，不含蓝牙地址、昵称、序列号、原始日志或健康数据。

自动发送默认关闭，须主动同意并成功发送一次才能启用，随时可在首页关闭。发送失败时不会改为公开提交。[反馈方式与隐私](docs/ADAPT_DEVICE.md#结果与隐私) · [反馈助手本身的问题](https://github.com/HeySound/HeySound-Helper/issues)

## 更新与构建

1.0 安装包保留了 HeyBuds 的通用第三方声明。助手本身未包含 Sparkle 更新框架，后续版本请从[助手发布页](https://github.com/HeySound/HeySound-Helper/releases)单独下载。

使用配有 Swift 6.4、macOS 27 SDK 和 Python 3 的 Apple 芯片 Mac。在本仓库根目录运行以下命令，无需下载另外两个项目。

```sh
bash scripts/build.sh
```

构建完成后，应用和 DMG 位于 `dist/`。仅编译可执行文件时可运行 `swift build --product HeyBudsHelper`。

## 来源与许可

本项目从 [HeyBuds 的 heysound-helper-v1.0 标签](https://github.com/HeySound/HeyBuds/tree/heysound-helper-v1.0) 独立维护。感谢 HeyBuds、[OppoPodsManager](https://github.com/Zhaoyi-ya/OppoPodsManager)、[EncoDeck](https://github.com/TIANLI0/EncoDeck) 的贡献者，以及 [kralonur](https://github.com/kralonur/edifier-speakers-ble) 和 [idlivada](https://github.com/idlivada/klipsch-promedia-lumina-mac-app) 公开音箱协议记录。

HeySound Helper 原创代码采用 [GPL-3.0-or-later](LICENSE) 许可。因包含 GPL-3.0-only 组件，组合发行适用 GPLv3。详见[第三方声明](THIRD_PARTY_NOTICES.md)和[许可原文](Licenses/)。本项目与所列品牌无隶属关系。
