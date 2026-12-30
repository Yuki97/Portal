// No hardware calls here. Check the same preconditions before selecting HDMI
// and again after the monitor has had time to change inputs.
struct DisplayPolicy {
  let activeCount: Int
  let builtInActive: Bool
  let lidOpen: Bool
  let externalIsMain: Bool
  let mirrored: Bool

  var allowsGame: Bool {
    activeCount == 2 && builtInActive && lidOpen && externalIsMain && !mirrored
  }

  static func canReuseID(_ id: UInt32, savedBoot: String?, currentBoot: String?) -> Bool {
    guard let boot = currentBoot, !boot.isEmpty else { return false }
    return id != 0 && boot == savedBoot
  }

  static func shouldRollback(attemptedSwitch: Bool, lidOpen: Bool) -> Bool {
    attemptedSwitch && lidOpen
  }
}
