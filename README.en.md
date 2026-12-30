<p align="center"><img src="Assets.xcassets/AppIcon.appiconset/icon_128x128@2x.png" width="114" alt="Portal"></p>

# Portal

**Switch between work and gaming from Mac Control Center.** [简体中文](README.md)

Turn on Game Mode to switch the monitor to your console and move Mac windows to the MacBook screen. Turn it off to restore your extended desktop.

| Portal window | Control Center |
| :---: | :---: |
| <img src="docs/images/portal.png" width="340" alt="Portal with blue Work Mode selected and orange Game Mode available"> | <img src="docs/images/control-center.png" width="151" alt="Game Mode in Control Center, showing the dual-display state"> |

Portal switches in the background without opening a window or taking focus. For a menu bar shortcut, enable 在菜单栏显示 Portal in the main window. The interface is in Simplified Chinese.

> **Source only.** Check [compatibility](#check-compatibility-first) before you [build and install](#build-and-use) with an Apple Development certificate.

## Check compatibility first

Portal targets the following setup. Other LG monitors are untested.

- **MacBook** with the lid open, Apple Silicon, macOS 27+ and Xcode 27+.
- **LG UltraFine** connected directly over USB-C as the primary display in an extended desktop. The vendor and model IDs must be `7789 23499`.
- **Console** connected to HDMI 1 and awake before switching. Tested with Nintendo Switch 2.

<details>
<summary>Check external display IDs in Terminal (read-only)</summary>

```sh
swift -e 'import CoreGraphics
var ids = [CGDirectDisplayID](repeating: 0, count: 16)
var n: UInt32 = 0
if CGGetActiveDisplayList(16, &ids, &n) == .success {
  for id in ids.prefix(Int(n)) where CGDisplayIsBuiltin(id) == 0 {
    print(CGDisplayVendorNumber(id), CGDisplayModelNumber(id))
  }
}'
```

</details>

## Build and use

```sh
git clone https://github.com/Yuki97/Portal.git
cd Portal
open Portal.xcodeproj
```

1. Sign in under **Xcode → Settings → Apple Accounts**. Select your team and use **Manage Certificates** to check or create an **Apple Development** certificate. Free Personal Teams are untested.
2. Under **PROJECT → Portal → Build Settings → All**, search for `Development Team` and select your team for Debug and Release.
3. Under **TARGETS → Signing & Capabilities**, check that **Portal** and **PortalControl** use Apple Development signing with the same team. For identifier conflicts, change the project-level `PORTAL_BUNDLE_ID`.
4. Select **Portal → My Mac** and press **⌘B**. Under **Products**, right-click `Portal.app`, choose **Show in Finder**, copy it to Applications and open it once.
5. In **Control Center → Edit Controls**, search for **Portal** and add 游戏模式 (Game Mode). Allow about four seconds for the picture to settle before switching back.

<details>
<summary>The window works but Control Center does nothing</summary>

With **Sign to Run Locally**, the window may work even when the control cannot switch displays. Check both signatures.

```sh
app="/Applications/Portal.app"
codesign --verify --deep --strict "$app"
for item in "$app" "$app/Contents/PlugIns/PortalControl.appex"; do
  codesign -dv --verbose=4 "$item" 2>&1 | grep -E '^(Identifier|TeamIdentifier|Authority|Signature)='
done
```

Both `TeamIdentifier` values must be present and match. If you see `not set` or `Signature=adhoc`, rebuild with Apple Development signing, replace the app and add the control again.

</details>

## Recovery

The toggle reflects the Mac desktop layout. Changing inputs manually can leave it out of sync with the monitor.

1. Open the MacBook lid and click 恢复双屏 (Restore Displays) in Portal.
2. If the console is still visible, select USB-C using the monitor buttons.
3. If the Mac still cannot detect the display, eject any storage attached through the monitor before reconnecting USB-C.

## Implementation

The [control](Control.swift) runs an [App Intent](Intent.swift) that calls [Switcher](Switcher.swift). Disabling the display can interrupt DDC access, so Portal selects HDMI 1 first. On return, it enables the display before selecting USB-C.

[Bridge.m](Bridge.m) uses private macOS APIs and an LG-specific DDC/CI command (`0xF4`, with `144` for HDMI 1 and `210` for USB-C). System updates may affect compatibility. USB devices, power delivery and window placement can behave differently across setups.

The host app is unsandboxed. The control extension is sandboxed. Portal stores preferences and recovery data locally and has no network or telemetry features.

<details>
<summary>Developer checks for display policy and unsigned builds</summary>

These commands do not switch displays. Use a signed build to test Control Center.

```sh
mkdir -p .build
swiftc DisplayPolicy.swift Tests/main.swift -o .build/check-policy
.build/check-policy
xcodebuild -project Portal.xcodeproj -scheme Portal -configuration Release \
  -destination 'platform=macOS,arch=arm64' -derivedDataPath .build/DerivedData \
  CODE_SIGNING_ALLOWED=NO build
```

</details>

## License

[MIT](LICENSE). Selected source files from [waydabber/m1ddc](https://github.com/waydabber/m1ddc/tree/13d3c78010cf0d6e04cbfd5875cf55c2eaa2d5c7) retain their [original MIT notice](Vendor/LICENSE).
