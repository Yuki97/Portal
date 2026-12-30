<p align="center"><img src="Assets.xcassets/AppIcon.appiconset/icon_128x128@2x.png" width="114" alt="Portal"></p>

# Portal

**Switch a shared monitor between your Mac and a console from Control Center.** [简体中文](README.md)

Changing a monitor's input can leave Mac windows on a desktop you can no longer see. Portal switches the input and the desktop layout together.

| Game Mode | Monitor | Mac desktop |
| --- | --- | --- |
| Off | USB-C | External primary display and extended laptop screen |
| On | HDMI 1 | Built-in screen only |

The Control Center toggle can launch Portal in the background. With the settings window closed and the optional menu bar item off, the app exits about four seconds after switching. Open Portal directly to change settings or restore both displays.

## Check compatibility first

This experimental build targets one setup. Keep the monitor's physical input selector within reach.

- Apple Silicon, macOS 27+, Xcode 27+. Tested on an M3 MacBook Air with macOS 27.3 and Xcode 27.3. The UI is in Simplified Chinese.
- Keep the laptop open. Connect the LG UltraFine directly via USB-C as the primary display in an extended desktop. Wake the console connected to HDMI 1. The tested console was a Nintendo Switch 2.
- Portal checks CoreGraphics vendor ID 7789 and model ID 23499. See the [read-only identification command](README.md#硬件适配). Other LG models may behave differently even if they share an identifier.
- The LG DDC/CI input command uses 0xF4 with values 144 for HDMI 1 and 210 for USB-C. The toggle reflects whether the Mac has only its internal panel active. Input readback is unreliable, so manual source changes or unplugging a cable can leave the toggle out of sync.

## Build and use

1. Open `Portal.xcodeproj` in Xcode. Select the Portal scheme and your Mac.
2. Set Development Team in the project build settings. Sign both targets with your own Apple Development identity and the same team. Customize `PORTAL_BUNDLE_ID` if needed. The extension adds `.Control`.
3. Build and run. In Control Center, choose Edit Controls, search for Portal and add 游戏模式 (Game Mode). Keep only one registered copy.
4. Allow about four seconds per switch. Avoid closing the lid or unplugging cables during a transition.

This is a source-only distribution. The [policy tests and unsigned build](README.md#构建) run without changing the display configuration.

## Recovery

Open the laptop and click 恢复双屏 (Restore Displays) in Portal. If the Mac desktop returns but the console is still visible, select USB-C using the monitor buttons. If the display is missing, eject any storage attached through its hub before reconnecting the cable. Portal rejects saved display IDs from previous boots.

## Implementation

[GameIntent](Intent.swift) runs in the main app. [Switcher](Switcher.swift) selects HDMI before disabling the external desktop. On return it enables the desktop before sending the USB-C command, since DDC access can disappear when the screen is disabled.

[Bridge.m](Bridge.m) relies on private macOS APIs that may change. The host app is unsandboxed and the control extension is sandboxed. Portal stores recovery information and preferences locally. It has no telemetry or network features. USB hub behavior, charging and window placement vary by setup.

When reporting compatibility, include the macOS version, monitor model, vendor and model IDs, cabling and observed behavior. Remove serial numbers, UUIDs and personal paths.

## License

[MIT](LICENSE). Selected source files from [waydabber/m1ddc](https://github.com/waydabber/m1ddc/tree/13d3c78010cf0d6e04cbfd5875cf55c2eaa2d5c7) retain their [original MIT notice](Vendor/LICENSE).
