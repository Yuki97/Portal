<p align="center"><img src="Assets.xcassets/AppIcon.appiconset/icon_128x128@2x.png" width="114" alt="Portal"></p>

# Portal

**用 Mac 控制中心，在双屏工作和主机游戏之间切换。**

[English](README.en.md) · [硬件适配](#硬件适配) · [本地安装](#构建) · [常见问题](#常见问题) · [恢复](#恢复)

一台 MacBook 和一台游戏主机共用外接显示器时，切换视频输入后，macOS 可能还在把窗口放到看不见的屏幕上。Portal 用同一个开关切换显示器输入源和 Mac 桌面布局。

| 控制中心 | 菜单栏（可选） |
| :---: | :---: |
| <img src="docs/images/control-center.png" width="151" alt="控制中心的游戏模式开关，当前为双屏"> | <img src="docs/images/menu-bar.png" width="109" alt="菜单栏中的游戏模式、恢复双屏、打开和退出 Portal"> |
| 点一次进入游戏模式，再点一次切回 | 打开 Portal，启用「在菜单栏显示 Portal」 |

> **目前仅发布源码。** 控制中心需要验证应用和扩展的签名身份。我们实测发现，使用临时签名（ad hoc）时，窗口里的按钮能切屏，控制中心却无法执行操作。我们尚未提供经 Developer ID 签名和 Apple 公证的安装包。请先确认硬件适配，再用自己的 Apple Development 证书在本机构建。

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

### 1. 打开工程

```sh
git clone https://github.com/Yuki97/Portal.git
cd Portal
open Portal.xcodeproj
```

也可以从 GitHub 的 **Code → Download ZIP** 下载源码，解压后打开 `Portal.xcodeproj`。

### 2. 在 Xcode 配置签名

1. 在 **Xcode → Settings → Apple Accounts** 登录 Apple 账户。没有付费开发者会员时，可以先试用自己的 **Personal Team**。免费团队有功能和有效期限制，可能需要定期重新签名。Portal 尚未单独验证免费团队的完整流程。参见 [Apple 账户与团队说明](https://developer.apple.com/help/account/basics/about-your-developer-account/)。
2. 选择团队，点 **Manage Certificates**。已有可用的 **Apple Development** 证书和私钥时直接使用，否则点 **+ → Apple Development** 创建。[Apple 证书管理指南](https://developer.apple.com/documentation/xcode/sharing-your-teams-signing-certificates)
3. 在左侧点蓝色 **Portal** 工程，选 **PROJECT → Portal → Build Settings**，切换到 **All**，搜索 `Development Team`，为 Debug 和 Release 选择自己的团队。工程默认采用手动签名。
4. 在 **TARGETS** 里分别检查 **Portal** 和 **PortalControl** 的 **Signing & Capabilities**。两者应使用同一个团队和有效的 **Apple Development** 签名，避免选择 **Sign to Run Locally**。如果标识冲突，在项目级修改 `PORTAL_BUNDLE_ID`，扩展会自动追加 `.Control`。不要提交个人签名配置。

### 3. 安装并验证

1. 选择 **Portal** scheme 和 **My Mac**，按 **⌘R** 运行。先检查窗口能否打开，再停止调试。
2. 从 Xcode 的 **Products** 找到 `Portal.app`，选择 **Show in Finder**，复制到「应用程序」并打开一次。后续从这里启动，避免同时运行多个副本。
3. 打开「控制中心 → 编辑控件」，搜索 **Portal**，添加「游戏模式」。若想使用菜单栏，在 Portal 窗口中开启「在菜单栏显示 Portal」。
4. 保持开盖并唤醒主机。退出 Portal，在控制中心打开游戏模式，看到主机画面后再关闭。每次切换预留约 4 秒，期间请勿拔线。检查双屏是否恢复，以及 Portal 有没有弹窗或抢焦点。

### 仅检查编译

以下命令在仓库根目录执行。它们测试显示保护逻辑并构建无签名版本，不会执行切屏。**请勿用这个构建验收控制中心。**

```sh
mkdir -p .build
swiftc DisplayPolicy.swift Tests/main.swift -o .build/check-policy
.build/check-policy
xcodebuild -project Portal.xcodeproj -scheme Portal -configuration Release \
  -destination 'platform=macOS,arch=arm64' -derivedDataPath .build/DerivedData \
  CODE_SIGNING_ALLOWED=NO build
```

## 常见问题

**窗口能切换，但控制中心点击无效或只弹出设置窗口？**

先检查主应用和扩展的签名。在终端运行下列只读命令。若应用位置不同，请修改第一行。

```sh
app="/Applications/Portal.app"
codesign --verify --deep --strict "$app"
for item in "$app" "$app/Contents/PlugIns/PortalControl.appex"; do
  codesign -dv --verbose=4 "$item" 2>&1 | grep -E '^(Identifier|TeamIdentifier|Authority|Signature)='
done
```

完整性检查通过后，再比较两个 `TeamIdentifier`。它们应相同且有效。若出现 `TeamIdentifier=not set`、`Signature=adhoc` 或系统日志中的 `Unable to get teamId`，请按上文重新签署两个目标、替换应用并重新添加控件。提前启动应用无法补上缺失的签名。

**找不到控件，或有两个同名开关？**

先把签名后的应用放入「应用程序」并启动一次。退出旧版，保留一个安装副本，移除旧控件后重新添加。开发版和公开版可能使用不同的 Bundle ID。日常切换不需要先打开 Portal。

**开关状态与显示器画面不一致？**

控件根据桌面布局判断状态。手动切换输入源后，请按下方步骤恢复。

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
