<p align="center"><img src="Assets.xcassets/AppIcon.appiconset/icon_128x128@2x.png" width="114" alt="Portal"></p>

# Portal

**Switch a shared monitor between your Mac and a console from Control Center.** [简体中文](README.md)

Changing a monitor's input can leave Mac windows on a desktop you can no longer see. Portal switches the input and the desktop layout together.

| Control Center | Menu bar (optional) |
| :---: | :---: |
| <img src="docs/images/control-center.png" width="151" alt="Game Mode in Control Center, showing the dual-display state"> | <img src="docs/images/menu-bar.png" width="109" alt="Portal menu with Game Mode, Restore Displays, Open and Quit"> |
| Click once to play and again to return | Enable 在菜单栏显示 Portal in the app |

> **Source only.** With an ad hoc signature, we could switch displays from the app window but Control Center could not invoke the action. We do not currently offer a Developer ID–signed, Apple-notarized download. Check hardware compatibility first, then [build locally](#build-and-use) with your own Apple Development certificate.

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

### 1. Open the project

```sh
git clone https://github.com/Yuki97/Portal.git
cd Portal
open Portal.xcodeproj
```

Alternatively, choose **Code → Download ZIP** on GitHub, extract the source and open `Portal.xcodeproj`.

### 2. Configure signing in Xcode

1. Sign in under **Xcode → Settings → Apple Accounts**. Without a paid membership, you can try your **Personal Team**. Apple limits capabilities and may require periodic reprovisioning. We have not independently tested the full Portal workflow with a free team. See [Apple’s account overview](https://developer.apple.com/help/account/basics/about-your-developer-account/).
2. Select the team and open **Manage Certificates**. Use an existing **Apple Development** certificate with its private key, or choose **+ → Apple Development** to create one. See [Apple’s certificate guide](https://developer.apple.com/documentation/xcode/sharing-your-teams-signing-certificates).
3. Click the blue **Portal** project in the navigator. Under **PROJECT → Portal → Build Settings → All**, search for `Development Team` and set your team for Debug and Release. This project uses manual signing by default.
4. Under **TARGETS**, check **Signing & Capabilities** for **Portal** and **PortalControl**. Both need the same team and a valid Apple Development identity. Avoid **Sign to Run Locally**. For identifier conflicts, change the project-level `PORTAL_BUNDLE_ID`. The extension appends `.Control`. Keep personal signing settings out of commits.

### 3. Install and test

1. Select the **Portal** scheme and **My Mac**, press **⌘R**, confirm the window opens and stop debugging.
2. Under **Products**, select `Portal.app` and choose **Show in Finder**. Copy it into Applications and open that copy once. Avoid running multiple copies.
3. In **Control Center → Edit Controls**, search for Portal and add 游戏模式 (Game Mode). Optionally enable 在菜单栏显示 Portal in the app window.
4. Leave the lid open and wake the console. Quit Portal, turn on Game Mode from Control Center and wait for the console picture. Turn it off again. Allow about four seconds per transition and keep cables connected. Confirm both displays return without Portal opening a window or taking focus.

The [policy tests and unsigned build](README.md#仅检查编译) only check the guard conditions and compilation. Use a signed build for Control Center testing.

## Troubleshooting

**The window works but Control Center does nothing or opens settings.**

Run these read-only checks. Adjust the first line if you installed Portal elsewhere.

```sh
app="/Applications/Portal.app"
codesign --verify --deep --strict "$app"
for item in "$app" "$app/Contents/PlugIns/PortalControl.appex"; do
  codesign -dv --verbose=4 "$item" 2>&1 | grep -E '^(Identifier|TeamIdentifier|Authority|Signature)='
done
```

After verifying integrity, check that both `TeamIdentifier` values match and are set. If you see `TeamIdentifier=not set`, `Signature=adhoc` or `Unable to get teamId` in the system log, rebuild both targets with your development identity, replace the app and add the control again. Launching the app first cannot supply a missing team identity.

**The control is missing or appears twice.**

Open the signed copy in Applications once. Quit older versions, keep one installed copy, remove stale controls and add the current one. Development and public builds may have different bundle IDs. You do not need to launch Portal before each switch.

**The toggle and monitor disagree.**

The control follows the Mac desktop layout. If you changed inputs manually, use the recovery steps below.

## Recovery

Open the laptop and click 恢复双屏 (Restore Displays) in Portal. If the Mac desktop returns but the console is still visible, select USB-C using the monitor buttons. If the display is missing, eject any storage attached through its hub before reconnecting the cable. Portal rejects saved display IDs from previous boots.

## Implementation

[GameIntent](Intent.swift) runs in the main app. [Switcher](Switcher.swift) selects HDMI before disabling the external desktop. On return it enables the desktop before sending the USB-C command, since DDC access can disappear when the screen is disabled.

[Bridge.m](Bridge.m) relies on private macOS APIs that may change. The host app is unsandboxed and the control extension is sandboxed. Portal stores recovery information and preferences locally. It has no telemetry or network features. USB hub behavior, charging and window placement vary by setup.

When reporting compatibility, include the macOS version, monitor model, vendor and model IDs, cabling and observed behavior. Remove serial numbers, UUIDs and personal paths.

## License

[MIT](LICENSE). Selected source files from [waydabber/m1ddc](https://github.com/waydabber/m1ddc/tree/13d3c78010cf0d6e04cbfd5875cf55c2eaa2d5c7) retain their [original MIT notice](Vendor/LICENSE).
