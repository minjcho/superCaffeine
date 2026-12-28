import Foundation

enum SleepSwitchClient {
    static func setDisabled(_ disabled: Bool) async -> SleepSwitchResult {
        let connection = NSXPCConnection(serviceName: "net.domzilla.caffeine.SleepSwitch")
        connection.remoteObjectInterface = NSXPCInterface(with: SleepSwitchProtocol.self)
        connection.resume()
        defer { connection.invalidate() }
        return await withCheckedContinuation { continuation in
            let proxy = connection.remoteObjectProxyWithErrorHandler { _ in
                continuation.resume(returning: .failed)
            }
            guard let service = proxy as? SleepSwitchProtocol else {
                continuation.resume(returning: .failed)
                return
            }
            service.setDisabled(disabled) { result in
                continuation.resume(returning: SleepSwitchResult(rawValue: result) ?? .failed)
            }
        }
    }
}
