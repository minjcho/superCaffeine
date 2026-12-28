import AppKit

/// Delay the button's normal click until the pressure sequence is resolved.
/// A trackpad can enter and leave stage 2 several times during one press.
final class ForceClickGestureRecognizer: NSGestureRecognizer {
    private var reachedDeepClick = false

    override func mouseDown(with event: NSEvent) {
        super.mouseDown(with: event)
        self.reachedDeepClick = false
        if event.modifierFlags.contains(.control) {
            self.state = .failed
        }
    }

    override func pressureChange(with event: NSEvent) {
        super.pressureChange(with: event)
        if event.stage >= 2 {
            self.reachedDeepClick = true
        }
    }

    override func mouseUp(with event: NSEvent) {
        super.mouseUp(with: event)
        guard self.reachedDeepClick, let view = self.view else {
            self.state = .failed
            return
        }
        let point = view.convert(event.locationInWindow, from: nil)
        self.state = view.bounds.contains(point) ? .recognized : .failed
    }

    override func reset() {
        super.reset()
        self.reachedDeepClick = false
    }
}
