import AppKit

/// On macOS 27 the menu bar can send a complete synthetic click at the
/// beginning of a physical press. Don't run the normal action until release.
@MainActor
final class StatusItemPress {
    enum Action: String {
        case click, forceClick, hold, cancelled
    }

    private var deepestStage = 0

    static func classify(
        deepClick: Bool,
        buttonDown: Bool,
        duration: Duration,
        distance: CGFloat
    ) -> Action? {
        if distance > 12 { return .cancelled }
        if deepClick { return .forceClick }
        if !buttonDown { return .click }
        if duration >= .milliseconds(400) { return .hold }
        return nil
    }

    func resolve() async -> Action {
        let start = ContinuousClock.now
        let origin = NSEvent.mouseLocation
        // Observe only pressure for this press, never other clicks or keys.
        let monitor = NSEvent.addGlobalMonitorForEvents(matching: .pressure) { event in
            self.deepestStage = max(event.stage, self.deepestStage)
        }
        let local = NSEvent.addLocalMonitorForEvents(matching: .pressure) { event in
            self.deepestStage = max(event.stage, self.deepestStage)
            return event
        }
        defer {
            if let monitor { NSEvent.removeMonitor(monitor) }
            if let local { NSEvent.removeMonitor(local) }
        }

        while !Task.isCancelled {
            let point = NSEvent.mouseLocation
            if let action = Self.classify(
                deepClick: self.deepestStage >= 2,
                buttonDown: NSEvent.pressedMouseButtons & 1 != 0,
                duration: start.duration(to: .now),
                distance: hypot(point.x - origin.x, point.y - origin.y)
            ) {
                if action == .click {
                    // Pressure and mouse-up travel on separate event streams.
                    // Allow a final pressure notification to reach the main loop.
                    try? await Task.sleep(for: .milliseconds(16))
                    guard !Task.isCancelled else { return .cancelled }
                    return self.deepestStage >= 2 ? .forceClick : .click
                }
                return action
            }
            try? await Task.sleep(for: .milliseconds(10))
        }
        return .cancelled
    }
}
