import SwiftUI
import WidgetKit

struct Failure: LocalizedError {
  let message: String
  init(_ message: String) { self.message = message }
  var errorDescription: String? { message }
}

@MainActor final class Switcher: ObservableObject {
  static let shared = Switcher()
  @Published var busy = false
  @Published var status = "准备就绪"
  @Published var game = internalOnly()
  @Published var connected = false
  @Published var failed = false
  private let defaults = UserDefaults.standard
  private let key = "restoreLG"
  private var saved: UInt32 { UInt32(clamping: defaults.integer(forKey: key)) }
  private var bootSession: String? {
    var data = [CChar](repeating: 0, count: 64)
    var length = data.count
    guard sysctlbyname("kern.bootsessionuuid", &data, &length, nil, 0) == 0 else { return nil }
    return String(cString: data)
  }
  private func lg() -> UInt32? {
    displays().first {
      CGDisplayVendorNumber($0) == 7789 && CGDisplayModelNumber($0) == 23499
        && CGDisplayIsBuiltin($0) == 0
    }
  }
  func refresh() {
    game = internalOnly()
    connected = game ? saved != 0 : lg() != nil && displays().count == 2
    guard !busy else { return }
    if let problem = defaults.string(forKey: "lastFailure") {
      status = problem
      failed = true
    } else if !connected {
      status = "请打开电脑上盖，连接外屏并启用扩展显示。"
    } else if game {
      status = "选择「工作模式」即可恢复双屏。"
    } else {
      status = saved != 0 ? "上次切换未完成，请恢复双屏。" : "进入游戏模式后，窗口会移到内屏。"
    }
  }
  private func pause(_ seconds: Double) async {
    await withCheckedContinuation { continuation in
      DispatchQueue.main.asyncAfter(deadline: .now() + seconds) { continuation.resume() }
    }
  }
  private func permitsGame(_ id: UInt32) -> Bool {
    let ids = displays()
    return ids.contains(id)
      && DisplayPolicy(
        activeCount: ids.count,
        builtInActive: ids.contains { CGDisplayIsBuiltin($0) != 0 },
        lidOpen: lidOpen() != 0,
        externalIsMain: CGDisplayIsMain(id) != 0,
        mirrored: CGDisplayIsInMirrorSet(id) != 0
      ).allowsGame
  }

  private func enter(attempted: inout Bool) async throws {
    if internalOnly() && saved != 0 {
      status = "已在内屏模式"
      return
    }
    guard let boot = bootSession, let id = lg(), permitsGame(id)
    else {
      throw Failure("请打开电脑上盖，启用扩展显示并将外屏设为主屏。")
    }
    defaults.set(Int(id), forKey: key)
    defaults.set(boot, forKey: "bootSession")
    attempted = true
    status = "正在切换到游戏模式…"
    guard selectInput(id, 144) == 0 else { throw Failure("无法发送游戏模式切换指令。") }
    await pause(2)
    guard lg() == id, permitsGame(id), setLG(id, 0) == 0
    else { throw Failure("无法停用外屏。") }
    await pause(1)
    guard internalOnly() else { throw Failure("未进入内屏模式") }
    status = "电脑已切换为仅用内屏。"
  }
  private func restore() async throws {
    status = "正在恢复双屏…"
    if lg() == nil, saved != 0, internalOnly() {
      guard
        DisplayPolicy.canReuseID(
          saved, savedBoot: defaults.string(forKey: "bootSession"), currentBoot: bootSession)
      else {
        throw Failure("请重新连接外屏后再恢复双屏。")
      }
      guard setLG(saved, 1) == 0 else { throw Failure("无法启用外屏，请检查连接。") }
      await pause(3)
    }
    for _ in 0..<4 {
      if let id = lg(), displays().count == 2,
        displays().contains(where: { CGDisplayIsBuiltin($0) != 0 }), selectInput(id, 210) == 0
      {
        defaults.removeObject(forKey: key)
        defaults.removeObject(forKey: "bootSession")
        status = "已恢复双屏。"
        return
      }
      await pause(0.6)
    }
    throw Failure("请在显示器上手动选择电脑对应的输入源。")
  }
  func change(_ on: Bool) async throws {
    guard !busy else { throw Failure("已有切换正在进行") }
    var attempted = false
    busy = true
    failed = false
    defaults.removeObject(forKey: "lastFailure")
    log.notice(
      "Request on=\(on) active=\(NSApp.isActive) visible=\(Lifecycle.panel?.isVisible == true)")
    let activity = ProcessInfo.processInfo.beginActivity(options: .userInitiated, reason: "切换显示器")
    defer {
      ProcessInfo.processInfo.endActivity(activity)
      refresh()
      busy = false
      log.notice(
        "Completed internalOnly=\(self.game) failed=\(self.failed) active=\(NSApp.isActive) visible=\(Lifecycle.panel?.isVisible == true)"
      )
      ControlCenter.shared.reloadControls(ofKind: kind)
    }
    do {
      if on { try await enter(attempted: &attempted) } else { try await restore() }
    } catch {
      var message = error.localizedDescription
      if DisplayPolicy.shouldRollback(attemptedSwitch: attempted, lidOpen: lidOpen() != 0) {
        do {
          try await restore()
          message += " 已尝试回切。"
        } catch { message += " " + error.localizedDescription }
      }
      failed = true
      defaults.set(message, forKey: "lastFailure")
      status = message
      throw Failure(message)
    }
  }
  func run(_ on: Bool) {
    Task {
      try? await change(on)
      Lifecycle.finishIfIdle()
    }
  }
}
