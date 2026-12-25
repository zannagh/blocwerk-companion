import UIKit

/// Turns what the recognisers of `GymMapTouches` see into moves of the view.
@MainActor
final class GymMapTouchTarget: NSObject, UIGestureRecognizerDelegate {
    var touches: GymMapTouches
    private var moving: Set<ObjectIdentifier> = []

    init(_ touches: GymMapTouches) {
        self.touches = touches
    }

    @objc func pan(_ pan: UIPanGestureRecognizer) {
        hold(pan)
        let moved = pan.translation(in: pan.view)
        pan.setTranslation(.zero, in: pan.view)
        touches.model.pan(by: CGSize(width: moved.x, height: moved.y))
    }

    @objc func pinch(_ pinch: UIPinchGestureRecognizer) {
        hold(pinch)
        touches.model.zoom(by: pinch.scale, around: pinch.location(in: pinch.view))
        pinch.scale = 1
    }

    @objc func tap(_ tap: UITapGestureRecognizer) {
        touches.tap(tap.location(in: tap.view))
    }

    @objc func doubleTap(_ tap: UITapGestureRecognizer) {
        touches.doubleTap(tap.location(in: tap.view))
    }

    private func hold(_ recognizer: UIGestureRecognizer) {
        if recognizer.state == .began || recognizer.state == .changed {
            moving.insert(ObjectIdentifier(recognizer))
        } else {
            moving.remove(ObjectIdentifier(recognizer))
        }
        if touches.isHeld == moving.isEmpty {
            touches.isHeld = !moving.isEmpty
        }
    }

    /// A finger from the screen's edge is the swipe back's: it may tap, and moves nothing.
    func gestureRecognizer(_ recognizer: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
        !(recognizer is UIPanGestureRecognizer) || touch.location(in: nil).x >= SwipeBackRule.edge
    }

    func gestureRecognizer(_ first: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer) -> Bool {
        first.view === other.view
    }
}
