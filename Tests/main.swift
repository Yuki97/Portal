func allowed(
  _ count: Int = 2, internalPanel: Bool = true, open: Bool = true,
  main: Bool = true, mirrored: Bool = false
) -> Bool {
  DisplayPolicy(
    activeCount: count, builtInActive: internalPanel, lidOpen: open,
    externalIsMain: main, mirrored: mirrored
  ).allowsGame
}
precondition(allowed())
precondition(!allowed(1))
precondition(!allowed(3))
precondition(!allowed(internalPanel: false))
precondition(!allowed(open: false))
precondition(!allowed(main: false))
precondition(!allowed(mirrored: true))
precondition(DisplayPolicy.canReuseID(3, savedBoot: "A", currentBoot: "A"))
precondition(!DisplayPolicy.canReuseID(0, savedBoot: "A", currentBoot: "A"))
precondition(!DisplayPolicy.canReuseID(3, savedBoot: "A", currentBoot: "B"))
precondition(!DisplayPolicy.canReuseID(3, savedBoot: nil, currentBoot: nil))
precondition(!DisplayPolicy.shouldRollback(attemptedSwitch: false, lidOpen: true))
precondition(!DisplayPolicy.shouldRollback(attemptedSwitch: true, lidOpen: false))
precondition(DisplayPolicy.shouldRollback(attemptedSwitch: true, lidOpen: true))
print("Display policy checks passed.")
