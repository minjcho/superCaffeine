import Foundation

/// Runs on demand as the logged-in user. Only pmset runs as root, under
/// the two exact command rules approved by the user in Sleep Control.
@main
final class SleepSwitch: NSObject, NSXPCListenerDelegate, SleepSwitchProtocol {
    static func main() {
        let delegate = SleepSwitch()
        let listener = NSXPCListener.service()
        listener.delegate = delegate
        withExtendedLifetime(delegate) { listener.resume() }
    }

    func listener(_: NSXPCListener, shouldAcceptNewConnection connection: NSXPCConnection) -> Bool {
        guard connection.effectiveUserIdentifier == getuid() else { return false }
        connection.exportedInterface = NSXPCInterface(with: SleepSwitchProtocol.self)
        connection.exportedObject = self
        connection.resume()
        return true
    }

    func setDisabled(_ disabled: Bool, withReply reply: @escaping (Int) -> Void) {
        let result = Self.apply(
            disabled: disabled,
            authorized: SleepPermission.isInstalled,
            read: SystemSleep.isDisabled,
            write: Self.runPMSet
        )
        reply(result.rawValue)
    }

    static func apply(
        disabled: Bool,
        authorized: Bool,
        read: () -> Bool?,
        write: (Bool) -> Bool
    ) -> SleepSwitchResult {
        guard let current = read() else { return .failed }
        if current == disabled { return .changed }
        guard authorized else { return .needsApproval }
        guard write(disabled), read() == disabled else { return .failed }
        return .changed
    }

    private static func runPMSet(_ disabled: Bool) -> Bool {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/sudo")
        // -n forbids prompting, -k ignores cached administrator credentials.
        process.arguments = ["-n", "-k", "--", "/usr/bin/pmset", "-a", "disablesleep", disabled ? "1" : "0"]
        process.environment = ["PATH": "/usr/bin:/bin:/usr/sbin:/sbin"]
        process.standardInput = FileHandle.nullDevice
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        do {
            try process.run()
            process.waitUntilExit()
            return process.terminationStatus == 0
        } catch {
            return false
        }
    }
}
