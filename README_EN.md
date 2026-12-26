<h1 align="center">HeySound Helper</h1>
<p align="center">Test Bluetooth headphone and speaker controls on your Mac, one setting at a time.</p>
<p align="center"><strong><a href="https://github.com/HeySound/HeySound-Helper/releases/download/v1.0/HeySoundHelper-arm64.dmg">Download HeySound Helper 1.0</a></strong> · Apple silicon · macOS 26 or later</p>
<p align="center"><a href="README.md">简体中文</a> · <a href="docs/ADAPT_DEVICE.md#english">Setup guide</a> · <a href="https://github.com/HeySound/HeySound-Helper/releases">Releases</a></p>

Use [HeyBuds](https://github.com/HeySound/HeyBuds) for everyday headphone controls and [HeySpeaker](https://github.com/HeySound/HeySpeaker) for speakers. Install Helper separately when you want to check whether a control works on your Mac. It reads the device state and shows the tests available for that device.

## Get started

1. Quit any older copy of the helper. Open the DMG, drag **HeySound Helper** to Applications and launch it. Existing headphone profiles still work.
2. Choose **Bluetooth headphones** or **Bluetooth speakers**. Helper checks the selected product’s stable release and setup profile online. Allow Bluetooth access when prompted. You can test either product on its own.
3. Test the connection first. A control test changes a real setting. Check the effect and follow the prompts to restore it. A test passes only when the device reports the expected values after both the change and the restoration. Skip a step or stop anytime. Verified results stay on your Mac.

| Works with Helper 1.0 | What you can test | Where to find results |
| --- | --- | --- |
| [HeyBuds 2.0](https://github.com/HeySound/HeyBuds/releases/tag/v2.0) | Battery, ANC, Transparency, Off and dual connection. Some models also offer EQ, spatial audio or gaming mode | Select the same headphones in HeyBuds to use verified controls |
| [HeySpeaker 0.3](https://github.com/HeySound/HeySpeaker/releases/tag/v0.3) | Volume on the current Bluetooth output. Input or lighting tests vary by model on EDIFIER M60, M90 and Klipsch ProMedia Lumina 2.1 | Reopen HeySpeaker and choose **Setup & feedback** to review local results |

Before testing a speaker, pause playback and quit HeySpeaker and any phone controller. Changing inputs may interrupt playback or play another source. **If restoration is unconfirmed, check the original setting on your device or Mac immediately.** Available controls depend on the model, firmware and actual readings. [See the steps and limits](docs/ADAPT_DEVICE.md#english)

<p align="center"><img src="docs/images/helper-en.png" width="390" alt="Off and ANC verified on simulated headphones, with Transparency still available to test"></p>
<p align="center"><sub>Simulated headphones. Off and ANC are verified. Transparency is still available to test.</sub></p>

## Saving and sharing

Finishing or stopping saves results to your Mac first. Keep them locally, export JSON or preview and send a private report without signing in. Reports contain only a public model or device category, software versions, confirmed headphone firmware when available and test results. They exclude Bluetooth addresses, nicknames, serial numbers, raw logs and health data.

Automatic sending is off by default. It requires explicit consent and a successful submission. You can turn it off on the home screen. A failed submission stays private. [Sharing options and privacy](docs/ADAPT_DEVICE.md#results-and-privacy) · [Report a problem with Helper](https://github.com/HeySound/HeySound-Helper/issues)

## Updates and builds

The 1.0 installer retains the shared HeyBuds third-party notices. Helper does not include the Sparkle update framework. Download new versions separately from [Helper releases](https://github.com/HeySound/HeySound-Helper/releases).

Use Swift 6.4, the macOS 27 SDK and Python 3 on an Apple silicon Mac. Run these commands from this repository’s root. No other project checkout is required.

```sh
bash scripts/build.sh
```

The script places the app and DMG in `dist/`. To compile just the executable, run `swift build --product HeyBudsHelper`.

## Origin and license

This independent project started from the [heysound-helper-v1.0 tag in HeyBuds](https://github.com/HeySound/HeyBuds/tree/heysound-helper-v1.0). Thanks to the contributors to HeyBuds, [OppoPodsManager](https://github.com/Zhaoyi-ya/OppoPodsManager) and [EncoDeck](https://github.com/TIANLI0/EncoDeck), and to [kralonur](https://github.com/kralonur/edifier-speakers-ble) and [idlivada](https://github.com/idlivada/klipsch-promedia-lumina-mac-app) for publishing speaker protocol notes.

Original HeySound Helper code is licensed under [GPL-3.0-or-later](LICENSE). The combined distribution includes GPL-3.0-only components and is distributed under GPLv3. See [third-party notices](THIRD_PARTY_NOTICES.md) and [license texts](Licenses/). This community project is independent of the listed brands.
