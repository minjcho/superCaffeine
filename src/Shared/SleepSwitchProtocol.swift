import Foundation

// The private XPC service accepts only the desired on/off value.
@objc(CaffeineSleepSwitchProtocol)
protocol SleepSwitchProtocol {
    func setDisabled(_ disabled: Bool, withReply reply: @escaping (Int) -> Void)
}

enum SleepSwitchResult: Int {
    case changed
    case needsApproval
    case failed
}

enum SleepPermission {
    static var rulePath: String {
        "/private/etc/sudoers.d/caffeine-sleep-\(getuid())"
    }

    static var isInstalled: Bool {
        var info = stat()
        return getuid() != 0 && lstat(self.rulePath, &info) == 0
            && info.st_uid == 0 && info.st_gid == 0
            && info.st_mode & S_IFMT == S_IFREG && info.st_mode & 0o7777 == 0o440
    }
}
