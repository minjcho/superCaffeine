import Foundation

/// Use file changes as a wake-up signal only. pmset remains the source of truth.
@MainActor
final class PowerSettingsObserver {
    private let path: String
    private let onChange: @MainActor () -> Void
    private var source: DispatchSourceFileSystemObject?

    init(
        path: String = "/Library/Preferences/com.apple.PowerManagement.plist",
        onChange: @escaping @MainActor () -> Void
    ) {
        self.path = path
        self.onChange = onChange
        self.observe()
    }

    func stop() {
        self.source?.cancel()
        self.source = nil
    }

    private func observe() {
        let fd = open(self.path, O_EVTONLY)
        guard fd >= 0 else { return }
        let source = DispatchSource.makeFileSystemObjectSource(
            fileDescriptor: fd,
            eventMask: [.write, .rename, .delete, .revoke],
            queue: .main
        )
        source.setCancelHandler { close(fd) }
        source.setEventHandler { [weak self] in
            guard let self, self.source != nil else { return }
            // Preferences can be replaced atomically, changing the inode.
            self.stop()
            self.observe()
            self.onChange()
        }
        self.source = source
        source.resume()
    }
}
