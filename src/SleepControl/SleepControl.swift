import AppKit

/// Only manages the per-account permission. This process never changes sleep.
@main
@MainActor
struct SleepControl {
    static func main() {
        let app = NSApplication.shared
        app.setActivationPolicy(.accessory)
        DispatchQueue.main.async {
            app.activate(ignoringOtherApps: true)
            self.confirmPermissionChange()
            app.terminate(nil)
        }
        app.run()
    }

    private static func confirmPermissionChange() {
        let removing = SleepPermission.isInstalled
        let alert = NSAlert()
        alert.messageText = removing
            ? String(localized: "Remove quick toggle access?", table: "SystemSleep")
            : String(localized: "Allow quick sleep toggles?", table: "SystemSleep")
        let explanation = removing
            ? String(
                localized: "This removes the permission for this account without changing sleep. The next toggle will require approval.",
                table: "SystemSleep"
            )
            : String(
                localized: "After approval, any app running as this user can run these two commands without a password. Access remains until removed in the Caffeine menu, even if you delete Caffeine.",
                table: "SystemSleep"
            )
        let caution = String(
            localized: "Sleep stays disabled even after quitting. Allow sleep before putting your Mac in a bag.",
            table: "SystemSleep"
        )
        alert.informativeText = """
        \(explanation)

        /usr/bin/pmset -a disablesleep 1
        /usr/bin/pmset -a disablesleep 0

        \(caution)

        \(SleepPermission.rulePath)
        """
        let action = removing
            ? String(localized: "Remove Access", table: "SystemSleep")
            : String(localized: "Allow", table: "SystemSleep")
        alert.addButton(withTitle: action)
        alert.addButton(withTitle: String(localized: "Cancel", table: "SystemSleep")).keyEquivalent = "\u{1b}"
        guard alert.runModal() == .alertFirstButtonReturn else { return }

        do {
            try SleepAuthorization.update(removing: removing)
        } catch {
            let failure = NSAlert()
            failure.alertStyle = .warning
            failure.messageText = String(localized: "Could not change quick toggle access.", table: "SystemSleep")
            failure.informativeText = SleepPermission.rulePath
            failure.runModal()
        }
    }
}
