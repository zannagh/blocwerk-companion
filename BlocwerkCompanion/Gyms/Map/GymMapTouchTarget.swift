import UIKit

/// Turns what the recognisers of `GymMapTouches` see into moves of the view.
@MainActor
final class GymMapTouchTarget: NSObject, UIGestureRecognizerDelegate {
    var touches: GymMapTouches
    /// The drag, which takes one finger or two.
    weak var drag: UIPanGestureRecognizer?
    private var moving: Set<ObjectIdentifier> = []
    /// The page that was stopped.
    private weak var page: UIScrollView?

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
        touches.doubleTap?(tap.location(in: tap.view))
    }

    /// Two fingers down hold the map, before they have moved it.
    @objc func twoFingers(_ press: UILongPressGestureRecognizer) {
        hold(press)
    }

    /// While two fingers are on a map inside a page, the page does not scroll with them, also when it already did.
    func stopPage(_ isStopped: Bool, above map: UIView?) {
        if isStopped, page == nil {
            var above = map?.superview
            while let view = above, !(view is UIScrollView) {
                above = view.superview
            }
            page = above as? UIScrollView
            page?.panGestureRecognizer.isEnabled = false
        } else if !isStopped {
            page?.panGestureRecognizer.isEnabled = true
            page = nil
        }
    }

    /// The map is taken down, maybe with fingers on it: no recogniser will say that they lifted.
    func letGo() {
        moving.removeAll()
        stopPage(false, above: nil)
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
        if touches.leavesOneFinger || touches.isInPager {
            stopPage(!moving.isEmpty, above: recognizer.view)
        }
    }

    /// A finger from the screen's edge is the swipe back's: it may tap, and moves nothing.
    func gestureRecognizer(_ recognizer: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
        !(recognizer is UIPanGestureRecognizer) || touch.location(in: nil).x >= SwipeBackRule.edge
    }

    /// A finger that moves the map does not turn the page around it.
    func gestureRecognizer(_ first: UIGestureRecognizer, shouldBeRequiredToFailBy other: UIGestureRecognizer) -> Bool {
        touches.isInPager && !touches.leavesOneFinger && first === drag
            && other is UIPanGestureRecognizer && other.view is UIScrollView
    }

    func gestureRecognizer(_ first: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer) -> Bool {
        // In a page the fingers on the map also count while the page's own drag runs; a tap does not.
        first.view === other.view
            || (touches.leavesOneFinger && !(first is UITapGestureRecognizer) && other is UIPanGestureRecognizer)
    }
}
