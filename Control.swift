import SwiftUI
import WidgetKit

struct ModeProvider: ControlValueProvider {
  var previewValue: Bool { false }
  func currentValue() async throws -> Bool { internalOnly() }
}
@main struct PortalControl: ControlWidget {
  var body: some ControlWidgetConfiguration {
    StaticControlConfiguration(kind: kind, provider: ModeProvider()) { game in
      ControlWidgetToggle("游戏模式", isOn: game, action: GameIntent()) { on in
        Label(on ? "内屏" : "双屏", systemImage: on ? "gamecontroller.fill" : "gamecontroller")
      }
    }
    .displayName("游戏模式")
    .description("开启后，外屏切到游戏设备，电脑只用内屏。关闭后恢复双屏。")
  }
}
