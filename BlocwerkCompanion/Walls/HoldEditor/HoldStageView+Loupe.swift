import UIKit

/// The magnifier on the bare photo: a finger that rests brings it, with its cross at the finger's spot, and from then on
/// moves the cross instead of the photo. With "Add" the new hold comes where the finger lifts; other tools do nothing.
/// A finger that lifts where it rested was a slow tap, and counts as one.
extension HoldStageView {
    static let loupeRest: TimeInterval = 0.25
    /// A finger that moved further than this before that time is up moves the photo.
    static let loupeSlop: CGFloat = 10
    static let loupeName = "loupe"

    func addLoupePress() {
        let press = UILongPressGestureRecognizer(target: self, action: #selector(pressedLoupe))
        press.name = Self.loupeName
        press.minimumPressDuration = Self.loupeRest
        press.allowableMovement = Self.loupeSlop
        press.delegate = self
        addGestureRecognizer(press)
    }

    /// Asked for each finger that comes down: a second one takes the magnifier away.
    func loupeReceives(_ press: UIGestureRecognizer, at point: CGPoint) -> Bool {
        guard press.numberOfTouches == 0, !lens.isResting else {
            endLoupe()
            return false
        }
        return takesLoupe(at: point)
    }

    /// Not where a finger already does something else: it drags the picked hold, works on its outline, or draws a cut.
    /// Nor while a direction is asked for, nor under VoiceOver, whose touches go to the photo as they did.
    func takesLoupe(at point: CGPoint) -> Bool {
        guard let viewport, isStill, session.pickingDirection == nil, !UIAccessibility.isVoiceOverRunning else {
            return false
        }
        // A finger that rests before it draws a pull or a squeeze is still drawing it.
        if session.tool == .pull, session.holdToAim(at: viewport.normalized(point)) != nil {
            return false
        }
        let onPicked = state.picked.map { HoldHitTest.hold(at: point, in: [$0], viewport: viewport) != nil } ?? false
        if state.showsPoints {
            return !onPicked && !takesOutline(at: point)
        }
        return !(onPicked && session.tool == .select)
    }

    /// No flight, no drag, no cut and no other finger's gesture.
    private var isStill: Bool {
        if case .drawing = state.toolStep {
            return false
        }
        return flightTarget == nil && !isDragging && !isMoving && !session.isReshaping
    }

    @objc func pressedLoupe(_ press: UILongPressGestureRecognizer) {
        let point = press.location(in: self)
        switch press.state {
        case .began:
            // Fingers that came down where the magnifier does not are still with the photo's own gesture.
            let fingers = gestureRecognizers?.first { $0 is UIPanGestureRecognizer }?.numberOfTouches ?? 0
            if isStill, fingers <= 1 {
                lens.rested(at: point)
                showLoupe(at: point)
            }
        case .changed:
            if lens.isResting {
                lens.crossMoved(to: point, slop: Self.loupeSlop)
                showLoupe(at: point)
            }
        case .ended:
            liftLoupe(at: point)
        default:
            lens.ended()
        }
    }

    /// Takes it away without adding anything, also while the finger still waits for it.
    func endLoupe() {
        if lens.isResting {
            lens.ended()
        }
        if let press = gestureRecognizers?.first(where: { $0.name == Self.loupeName }) {
            press.isEnabled = false
            press.isEnabled = true
        }
    }

    private func liftLoupe(at point: CGPoint) {
        guard lens.isResting else {
            return
        }
        lens.crossMoved(to: point, slop: Self.loupeSlop)
        let isTap = !lens.hasLeftRest || session.tool == .add
        lens.ended()
        if isTap {
            tap(at: point)
        }
    }

    private func showLoupe(at point: CGPoint) {
        guard let viewport, let photo else {
            return
        }
        lens.view.show(photo, hold: nil, others: state.holds, aim: viewport.normalized(point), shown: viewport.size)
        lens.place(over: self, finger: point, reach: OutlinePointsLayer.pickedDot)
    }
}
