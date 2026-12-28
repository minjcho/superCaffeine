/// Blocking system sleep always includes a running Caffeine session.
enum CaffeineMode: CaseIterable {
    case off
    case active
    case activeWithSystemSleepBlocked

    var isActive: Bool { self != .off }
    var blocksSystemSleep: Bool { self == .activeWithSystemSleepBlocked }
    var imageName: String { self.isActive ? "active" : "inactive" }

    var afterClick: Self { self.isActive ? .off : .active }
    var afterForceClick: Self { self.blocksSystemSleep ? .active : .activeWithSystemSleepBlocked }

    func syncingSystemSleep(disabled: Bool) -> Self {
        if disabled { return .activeWithSystemSleepBlocked }
        return self.isActive ? .active : .off
    }
}
