import AppIntents
import CoreGraphics
import Foundation

let kind = "local.portal.LG.Game"
func displays() -> [CGDirectDisplayID] {
  var ids = [CGDirectDisplayID](repeating: 0, count: 16)
  var count: UInt32 = 0
  guard CGGetActiveDisplayList(16, &ids, &count) == .success else { return [] }
  return Array(ids.prefix(Int(count)))
}
func internalOnly() -> Bool {
  let ids = displays()
  return ids.count == 1 && CGDisplayIsBuiltin(ids[0]) != 0
}

struct GameIntent: SetValueIntent {
  static let title: LocalizedStringResource = "切换游戏模式"
  static var supportedModes: IntentModes { .background }
  static var allowedExecutionTargets: IntentExecutionTargets { .main }
  @Parameter(title: "游戏模式") var value: Bool
  @MainActor func perform() async throws -> some IntentResult {
    #if HOST
      Lifecycle.intentStarted = true
      defer { Lifecycle.finishIfIdle() }
      try await Switcher.shared.change(value)
    #else
      try rejectExtensionExecution()
    #endif
    return .result()
  }
}
#if !HOST
  private func rejectExtensionExecution() throws { throw CocoaError(.featureUnsupported) }
#endif
