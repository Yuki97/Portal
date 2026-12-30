import OSLog
import SwiftUI
import WidgetKit

let log = Logger(subsystem: Bundle.main.bundleIdentifier ?? "Portal", category: "Session")

@MainActor final class Lifecycle: NSObject, NSApplicationDelegate {
  static var intentStarted = false
  static var panel: NSWindow?
  static var idle: Task<Void, Never>?

  static func finishIfIdle() {
    idle?.cancel()
    idle = Task {
      do { try await Task.sleep(for: .seconds(4)) } catch { return }
      guard !Switcher.shared.busy, panel?.isVisible != true,
        !UserDefaults.standard.bool(forKey: "menu")
      else { return }
      log.notice("Idle exit")
      NSApp.terminate(nil)
    }
  }

  func applicationDidFinishLaunching(_ notification: Notification) {
    log.notice("Launch active=\(NSApp.isActive)")
    let center = NotificationCenter.default
    center.addObserver(
      self, selector: #selector(screenChanged),
      name: NSApplication.didChangeScreenParametersNotification, object: nil)
    NSWorkspace.shared.notificationCenter.addObserver(
      self, selector: #selector(screenChanged), name: NSWorkspace.didWakeNotification, object: nil)
    center.addObserver(
      self, selector: #selector(activated), name: NSApplication.didBecomeActiveNotification,
      object: nil)
    // App Intents and Finder can both cold-start the agent. Only show UI for a user open.
    if NSAppleEventManager.shared().currentAppleEvent?.eventID == kAEOpenApplication {
      requestedOpen()
    }
  }
  @objc func activated() { log.notice("Portal became active") }
  @objc func screenChanged() {
    if !Switcher.shared.busy {
      Switcher.shared.refresh()
      ControlCenter.shared.reloadControls(ofKind: kind)
    }
  }
  private func requestedOpen() {
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
      if !Self.intentStarted { Self.show() }
    }
  }
  func applicationOpenUntitledFile(_ sender: NSApplication) -> Bool {
    requestedOpen()
    return true
  }
  func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool
  {
    Self.show()
    return false
  }
  static func show() {
    idle?.cancel()
    if panel == nil {
      let window = NSWindow(contentViewController: NSHostingController(rootView: Panel()))
      window.styleMask = [.titled, .closable, .miniaturizable, .fullSizeContentView]
      window.titlebarAppearsTransparent = true
      window.titleVisibility = .hidden
      window.title = "Portal"
      window.isReleasedWhenClosed = false
      window.isRestorable = false
      window.center()
      panel = window
      NotificationCenter.default.addObserver(
        forName: NSWindow.willCloseNotification, object: window, queue: .main
      ) { _ in
        Task { @MainActor in Self.finishIfIdle() }
      }
    }
    Switcher.shared.refresh()
    log.notice("Showing settings")
    NSApp.activate()
    panel?.makeKeyAndOrderFront(nil)
  }
  func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
    Switcher.shared.busy ? .terminateCancel : .terminateNow
  }
}

struct Panel: View {
  @ObservedObject var model = Switcher.shared
  @AppStorage("menu") var menu = false
  private static let icon =
    Bundle.main.url(forResource: "AppIcon", withExtension: "icns")
    .flatMap { NSImage(contentsOf: $0) } ?? NSApp.applicationIconImage!
  private func gate(_ game: Bool) -> some View {
    let selected = model.game == game && model.connected
    let tint: Color = game ? .orange : .blue
    return Button {
      if !selected { model.run(game) }
    } label: {
      VStack(alignment: .leading, spacing: 14) {
        HStack {
          ZStack {
            Ellipse().stroke(tint, lineWidth: 3).frame(width: 19, height: 34)
              .rotationEffect(.degrees(16)).shadow(color: tint.opacity(0.65), radius: 5)
            Ellipse().stroke(.white.opacity(0.65), lineWidth: 1).frame(width: 19, height: 34)
              .rotationEffect(.degrees(16))
          }.frame(width: 32, height: 38)
          Spacer()
          if selected {
            Image(systemName: "checkmark.circle.fill").foregroundStyle(tint).font(.title3)
          }
        }
        VStack(alignment: .leading, spacing: 4) {
          Text(game ? "游戏模式" : "工作模式").font(.headline)
          Text(game ? "仅用内屏" : "扩展双屏").foregroundStyle(.secondary).font(
            .callout)
        }
      }.padding(16).frame(maxWidth: .infinity, alignment: .leading)
        .background(tint.opacity(selected ? 0.12 : 0.025), in: .rect(cornerRadius: 18))
        .overlay(
          RoundedRectangle(cornerRadius: 18).stroke(
            selected ? tint.opacity(0.8) : Color.secondary.opacity(0.18),
            lineWidth: selected ? 1.6 : 1)
        )
        .contentShape(.rect(cornerRadius: 18))
    }.buttonStyle(.plain).accessibilityValue(selected ? "已选择" : "")
      .disabled(model.busy || (game && !model.connected))
  }

  var body: some View {
    VStack(alignment: .leading, spacing: 18) {
      HStack(spacing: 10) {
        Image(nsImage: Self.icon).resizable().frame(width: 62, height: 62)
        VStack(alignment: .leading, spacing: 3) {
          Text("Portal").font(.system(size: 24, weight: .semibold, design: .rounded))
          Text("显示模式切换").foregroundStyle(.secondary)
        }
        Spacer()
        if model.busy { ProgressView().controlSize(.small) }
      }
      HStack(spacing: 12) {
        gate(false)
        gate(true)
      }
      Text(model.status).font(.callout).foregroundStyle(
        model.failed ? Color.orange : Color.secondary
      )
      .fixedSize(horizontal: false, vertical: true)
      VStack(alignment: .leading, spacing: 8) {
        Toggle(isOn: $menu) {
          HStack {
            Text("在菜单栏显示 Portal")
            Spacer()
          }
        }.toggleStyle(.switch)
        Text(menu ? "关闭窗口后，Portal 将留在菜单栏。" : "关闭窗口后自动退出。控制中心仍可随时切换。")
          .font(.callout).foregroundStyle(.secondary)
      }.padding(15).glassEffect(.regular, in: .rect(cornerRadius: 18))
      HStack {
        Button("退出 Portal") { NSApp.terminate(nil) }.buttonStyle(.plain).foregroundStyle(.secondary)
          .keyboardShortcut("q")
        Spacer()
        Button("恢复双屏", systemImage: "arrow.counterclockwise") { model.run(false) }
          .buttonStyle(.glass)
      }.disabled(model.busy)
    }.padding(24).padding(.top, 10).frame(width: 436)
      .background(
        LinearGradient(
          colors: [.blue.opacity(0.09), .clear, .orange.opacity(0.07)], startPoint: .topLeading,
          endPoint: .bottomTrailing))
  }
}
@main struct PortalApp: App {
  @NSApplicationDelegateAdaptor(Lifecycle.self) var lifecycle
  @AppStorage("menu") var menu = false
  @ObservedObject var model = Switcher.shared
  var body: some Scene {
    Settings { EmptyView() }
    MenuBarExtra("Portal", systemImage: "gamecontroller", isInserted: $menu) {
      Button("游戏模式") { model.run(true) }.disabled(model.busy)
      Button("恢复双屏") { model.run(false) }.disabled(model.busy)
      Divider()
      Button("打开 Portal") { Lifecycle.show() }
      Button("退出 Portal") { NSApp.terminate(nil) }.disabled(model.busy)
    }
  }
}
