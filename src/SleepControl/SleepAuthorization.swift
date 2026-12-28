import Foundation

/// Only the consent window calls this code. The only variable in the commands
/// and file name is the numeric real user ID supplied by macOS.
enum SleepAuthorization {
    enum Failure: Error {
        case invalidUser
        case authorizationFailed
        case verificationFailed
    }

    static var rule: String {
        "#\(getuid()) ALL = (root) NOPASSWD: NOSETENV: /usr/bin/pmset -a disablesleep 0, /usr/bin/pmset -a disablesleep 1"
    }

    static func scriptSource(removing: Bool) -> String {
        let preamble = """
        set -eu
        umask 077
        target='\(SleepPermission.rulePath)'
        rule='\(self.rule)'
        """
        // A dot keeps the staging file out of sudoers.d's include list. A hard
        // link publishes the validated file atomically without replacing a file.
        let install = """
        test ! -e "$target" && test ! -L "$target" || exit 1
        /usr/sbin/visudo -cq
        tmp=$(/usr/bin/mktemp "$target.XXXXXXXX")
        trap '/bin/rm -f "$tmp"' EXIT
        printf '%s\\n' "$rule" > "$tmp"
        /usr/sbin/chown root:wheel "$tmp"
        /bin/chmod 0440 "$tmp"
        /usr/sbin/visudo -cqf "$tmp"
        /bin/ln "$tmp" "$target"
        if ! /usr/sbin/visudo -cq; then
            /bin/rm -f "$target"
            exit 1
        fi
        """
        // Do not remove a file another administrator has edited or replaced.
        let remove = """
        test -f "$target" && test ! -L "$target" || exit 1
        printf '%s\\n' "$rule" | /usr/bin/cmp -s - "$target"
        /bin/rm "$target"
        """
        let shell = preamble + "\n" + (removing ? remove : install)
        let escaped = shell.replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "\"", with: "\\\"")
            .replacingOccurrences(of: "\n", with: "\\n")
        return "do shell script \"\(escaped)\" with administrator privileges"
    }

    static func update(removing: Bool) throws {
        guard getuid() != 0 else { throw Failure.invalidUser }
        guard let script = NSAppleScript(source: self.scriptSource(removing: removing)) else {
            throw Failure.authorizationFailed
        }
        var error: NSDictionary?
        script.executeAndReturnError(&error)
        if let error {
            let code = error[NSAppleScript.errorNumber] as? Int
            if code == -128 || code == -60006 { return }
            throw Failure.authorizationFailed
        }
        guard SleepPermission.isInstalled != removing else { throw Failure.verificationFailed }
    }
}
