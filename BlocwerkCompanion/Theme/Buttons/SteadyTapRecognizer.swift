import UIKit
import UIKit.UIGestureRecognizerSubclass

/// A tap that fails once the finger moves more than `TapSlop` from where it went down (in the window, so a scroll
/// underneath counts as moving). It only ends, never begins, so a swipe back, a scroll or a panel swipe that claims the
/// touch takes it over and this one fails.
final class SteadyTapRecognizer: UIGestureRecognizer {
    /// Down and still within the slop, for the pressed look.
    var onPress: ((Bool) -> Void)?
    private var start: CGPoint?

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent) {
        guard start == nil, touches.count == 1, let touch = touches.first else {
            state = .failed
            return
        }
        start = touch.location(in: nil)
        onPress?(true)
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent) {
        if !staysPut(touches) {
            state = .failed
        }
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent) {
        state = staysPut(touches) ? .ended : .failed
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent) {
        state = .failed
    }

    override func reset() {
        super.reset()
        if start != nil {
            onPress?(false)
        }
        start = nil
    }

    private func staysPut(_ touches: Set<UITouch>) -> Bool {
        guard let start, let touch = touches.first else {
            return false
        }
        return TapSlop.staysPut(from: start, to: touch.location(in: nil))
    }
}
