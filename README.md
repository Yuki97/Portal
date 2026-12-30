<p align="center"><img src="Assets.xcassets/AppIcon.appiconset/icon_128x128@2x.png" width="114" alt="Portal"></p>

# Portal

**用 Mac 控制中心，在双屏工作和主机游戏之间切换。**

[English](README.en.md) · [硬件适配](#硬件适配) · [构建](#构建) · [恢复](#恢复)

一台 MacBook 和一台游戏主机共用外接显示器时，切换视频输入后，macOS 可能还在把窗口放到看不见的屏幕上。Portal 用同一个开关切换显示器输入源和 Mac 桌面布局。

| 控制中心 | 外接显示器 | Mac 桌面 |
| --- | --- | --- |
| 🔵 关闭游戏模式 | USB-C，显示 Mac | 外屏为主屏，内屏扩展 |
| 🟠 开启游戏模式 | HDMI 1，显示游戏主机 | 仅使用内屏 |

从控制中心触发时，Portal 可以从完全退出状态在后台启动。默认没有 Dock 图标，也不常驻菜单栏。没有打开设置且菜单栏图标关闭时，切换完成约 4 秒后进程退出。直接打开应用可选择模式、启用菜单栏图标或恢复双屏。

## 硬件适配

> 目前是针对一套设备的实验性实现。请先确认接线和硬件编号，保留显示器实体按键作为恢复方式。

- **开发环境**：Apple Silicon、macOS 27+、Xcode 27+。实测环境为 M3 MacBook Air、macOS 27.3、Xcode 27.3。界面为简体中文。
- **接线**：MacBook 开盖，USB-C 直连一台 LG UltraFine。使用扩展模式，外屏设为主屏。游戏主机接 HDMI 1，切换前唤醒。实测主机为 Nintendo Switch 2。
- **识别条件**：CoreGraphics 返回的厂商编号为 7789，型号编号为 23499。这个组合未必唯一对应一个零售型号。同品牌或同系列的其他显示器可能使用不同指令。
- **协议**：LG 专用 DDC/CI 代码 0xF4，HDMI 1 对应 144，USB-C 对应 210。标准输入源回读无法可靠确认画面，开关依据 Mac 是否仅有内屏活跃。手动换源或拔线后，两者可能不一致。

可在终端只读查看当前活跃显示器的编号，以下命令不会切屏。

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

## 构建

1. 克隆仓库，使用 Xcode 打开 `Portal.xcodeproj`，选中 **Portal** scheme 和本机。
2. 在项目的 Build Settings 中设置自己的 Development Team。主应用和 PortalControl 扩展须使用同一团队及有效的 Apple Development 身份。可修改项目级 `PORTAL_BUNDLE_ID` 避免冲突，扩展自动追加 `.Control`。
3. 构建并运行，打开「控制中心 → 编辑控件」，搜索 Portal，添加「游戏模式」。尽量只注册一个构建副本。
4. 第一次使用时，先确认可以用显示器按键选回 USB-C。每次切换请等约 4 秒，过程中保持开盖和连接。

仓库仅发布源码。以下检查不会安装应用、注册控件或切换显示器。无签名构建仅用于验证编译。

```sh
mkdir -p .build
swiftc DisplayPolicy.swift Tests/main.swift -o .build/check-policy
.build/check-policy
xcodebuild -project Portal.xcodeproj -scheme Portal -configuration Release \
  -destination 'platform=macOS,arch=arm64' -derivedDataPath .build/DerivedData \
  CODE_SIGNING_ALLOWED=NO build
```

## 恢复

1. 先打开电脑上盖，打开 Portal，点击「恢复双屏」。
2. 如果桌面已恢复但外屏仍显示游戏，请用显示器按键手动选 USB-C。
3. 如果 macOS 仍找不到外屏，先安全推出接在显示器上的存储设备，再重新插接 USB-C。跨系统重启时 Portal 会拒绝复用上一次启动的显示器编号。

## 工作原理与限制

[控件](Control.swift) 通过 [App Intent](Intent.swift) 在主应用后台执行。[Switcher](Switcher.swift) 先发 HDMI 指令，再停用外屏。返回时顺序相反，先启用外屏再发 USB-C 指令。禁用外屏期间 DDC 通道可能不可用。

[硬件桥接](Bridge.m) 使用私有 macOS 接口，系统更新可能影响行为。主应用未启用 App Sandbox，控件扩展启用了沙盒。没有联网或遥测功能。恢复记录和菜单栏偏好保存在本机。不同显示器的 USB 集线器、供电和窗口位置恢复行为可能不同。

提交兼容性反馈时，请提供系统版本、显示器型号、厂商和型号编号、接线以及实际画面。请删去序列号、UUID 和个人路径。

## 许可与致谢

Portal 使用 [MIT 许可证](LICENSE)。DDC 通信使用 [waydabber/m1ddc](https://github.com/waydabber/m1ddc/tree/13d3c78010cf0d6e04cbfd5875cf55c2eaa2d5c7) 的部分源码，原始声明见 [Vendor/LICENSE](Vendor/LICENSE)。
