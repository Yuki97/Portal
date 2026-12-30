<p align="center"><img src="Assets.xcassets/AppIcon.appiconset/icon_128x128@2x.png" width="114" alt="Portal"></p>

# Portal

**从 Mac 控制中心一键切换工作模式和游戏模式。** [English](README.en.md)

打开「游戏模式」，外接显示器切到游戏主机，Mac 窗口移回 MacBook 内屏。关闭后，Mac 恢复扩展双屏。

| Portal 主界面 | 控制中心 |
| :---: | :---: |
| <img src="docs/images/portal.png" width="340" alt="Portal 主窗口，蓝色工作模式已选中，橙色游戏模式仅使用内屏"> | <img src="docs/images/control-center.png" width="151" alt="控制中心的游戏模式开关，当前为双屏"> |

切换时 Portal 在后台运行，不弹窗、不抢焦点。需要菜单栏快捷入口时，可在主窗口开启「在菜单栏显示 Portal」。

> **目前仅提供源码。** 请先确认[硬件适配](#硬件适配)，再用 Apple Development 证书[构建并安装](#构建)。

## 硬件适配

Portal 目前只针对以下配置开发，其他 LG 显示器未验证。

- **MacBook** 开盖使用，Apple Silicon，macOS 27+，Xcode 27+。
- **LG UltraFine** 通过 USB-C 直连 MacBook，设为扩展桌面的主屏。厂商编号和型号编号须为 `7789 23499`。
- **游戏主机** 接 HDMI 1，切换前先唤醒。实测设备为 Nintendo Switch 2。

<details>
<summary>在终端查看外接显示器编号（只读）</summary>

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

## 构建

```sh
git clone https://github.com/Yuki97/Portal.git
cd Portal
open Portal.xcodeproj
```

1. 在 **Xcode → Settings → Apple Accounts** 登录，选择团队，在 **Manage Certificates** 中确认或创建 **Apple Development** 证书。免费 Personal Team 尚未验证。
2. 在 **PROJECT → Portal → Build Settings → All** 搜索 `Development Team`，为 Debug 和 Release 选择自己的团队。
3. 在 **TARGETS → Signing & Capabilities** 检查 **Portal** 和 **PortalControl**，两者须使用同一团队的 Apple Development 签名。若标识冲突，修改工程级 `PORTAL_BUNDLE_ID`。
4. 选择 **Portal → My Mac**，按 **⌘B** 构建。在 **Products** 中右键点击 `Portal.app`，选择 **Show in Finder**，复制到「应用程序」并打开一次。
5. 在「控制中心 → 编辑控件」搜索 **Portal**，添加「游戏模式」。每次切换约需 4 秒，请等画面稳定后再切回。

<details>
<summary>主窗口能切换，控制中心无响应？</summary>

使用 **Sign to Run Locally** 时，主窗口可能可用，但控件无法执行切换。运行以下命令检查签名。

```sh
app="/Applications/Portal.app"
codesign --verify --deep --strict "$app"
for item in "$app" "$app/Contents/PlugIns/PortalControl.appex"; do
  codesign -dv --verbose=4 "$item" 2>&1 | grep -E '^(Identifier|TeamIdentifier|Authority|Signature)='
done
```

两个 `TeamIdentifier` 应相同且有效。若显示 `not set` 或 `Signature=adhoc`，请按上面的步骤重新签名构建、替换应用并重新添加控件。

</details>

## 恢复

控件根据 Mac 的桌面布局判断状态。手动换源后，开关可能与实际画面不一致。

1. 打开 MacBook 上盖，在 Portal 中点击「恢复双屏」。
2. 若外屏仍显示游戏画面，用显示器按键选择 USB-C。
3. 若 Mac 仍未识别外屏，先安全推出连接到显示器的存储设备，再重新插接 USB-C。

## 工作原理与限制

[控制中心控件](Control.swift) 通过 [App Intent](Intent.swift) 调用[切换逻辑](Switcher.swift)。停用外屏后，DDC 通道可能不可用，因此进入游戏模式时先切到 HDMI 1，再停用外屏。返回时先启用外屏，再切回 USB-C。

[硬件桥接](Bridge.m) 使用 macOS 私有接口和 LG 专用 DDC/CI 指令（`0xF4`，HDMI 1 为 `144`，USB-C 为 `210`）。系统更新可能影响兼容性。USB 外设、供电和窗口位置的恢复情况因设备而异。

主应用未启用 App Sandbox，控件扩展已启用。偏好和恢复记录仅保存在本机，无联网或遥测功能。

<details>
<summary>开发者检查：运行显示保护测试并构建无签名版本</summary>

以下命令不会切屏。测试控制中心需要使用签名版本。

```sh
mkdir -p .build
swiftc DisplayPolicy.swift Tests/main.swift -o .build/check-policy
.build/check-policy
xcodebuild -project Portal.xcodeproj -scheme Portal -configuration Release \
  -destination 'platform=macOS,arch=arm64' -derivedDataPath .build/DerivedData \
  CODE_SIGNING_ALLOWED=NO build
```

</details>

## 许可与致谢

Portal 使用 [MIT 许可证](LICENSE)。DDC 通信使用 [waydabber/m1ddc](https://github.com/waydabber/m1ddc/tree/13d3c78010cf0d6e04cbfd5875cf55c2eaa2d5c7) 的部分源码，原始声明见 [Vendor/LICENSE](Vendor/LICENSE)。
