import UIKit
import UIKit.UIGestureRecognizerSubclass

/// One finger on a wall's photo, on its way to the magnifier. It only watches until the finger has stayed put for
/// `holdTime`, so a drag that starts on the photo scrolls the page: it fails once the finger moves more than
/// `PanelPress.slop`, and a scroll that claims the touch takes it over. From then on the touch is the magnifier's.
final class PanelPressRecognizer: UIGestureRecognizer {
    static let holdTime: Duration = .milliseconds(450)

    /// How long this one waits; the magnifier's time unless set.
    var holdTime = PanelPressRecognizer.holdTime

    /// The finger came down.
    var onDown: (() -> Void)?
    /// The finger is somewhere, first where it came down.
    var onMove: (() -> Void)?
    /// The finger stayed put: the magnifier may show.
    var onHold: (() -> Void)?
    /// The finger is up, or the touch was cancelled or taken over. Once after every `onDown`.
    var onUp: (() -> Void)?

    private var finger: UITouch?
    private var start = CGPoint.zero
    private var hold: Task<Void, Never>?

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent) {
        guard finger == nil, touches.count == 1, let touch = touches.first else {
            // A second finger pulls or zooms the photo; under the magnifier it does nothing.
            if state == .possible {
                state = .failed
            } else {
                touches.forEach { ignore($0, for: event) }
            }
            return
        }
        finger = touch
        start = touch.location(in: nil)
        onDown?()
        onMove?()
        hold = Task { [weak self, holdTime] in
            try? await Task.sleep(for: holdTime)
            guard !Task.isCancelled, let self, finger != nil, state == .possible else {
                return
            }
            state = .began
            onHold?()
        }
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent) {
        guard let finger, touches.contains(finger) else {
            return
        }
        onMove?()
        if state == .possible {
            let now = finger.location(in: nil)
            if hypot(now.x - start.x, now.y - start.y) > PanelPress.slop {
                state = .failed
            }
        } else {
            state = .changed
        }
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent) {
        state = state == .possible ? .failed : .ended
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent) {
        state = state == .possible ? .failed : .cancelled
    }

    override func reset() {
        super.reset()
        hold?.cancel()
        hold = nil
        if finger != nil {
            finger = nil
            onUp?()
        }
    }
}
