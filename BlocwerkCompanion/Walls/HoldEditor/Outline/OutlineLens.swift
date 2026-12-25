import UIKit

/// The magnifier while a finger works on the outline: it comes with a resting or slow finger (`PrecisionLens`), stands
/// straight above it and lies over everything in the window, so only the screen's edge cuts it. On the bare photo it is
/// there from `rested` to `ended`, however fast the finger goes.
@MainActor
final class OutlineLens {
    let view = OutlineLensView()
    private var rule = PrecisionLens()
    private var clock: CADisplayLink?
    /// Told when the rule shows or hides it without a movement: a resting finger sends none.
    private var changed: () -> Void = {}

    /// A finger rested on the bare photo and has not lifted yet.
    private(set) var isResting = false

    var isShown: Bool {
        isResting || rule.isShown
    }

    /// Where that finger rested.
    private var rest = CGPoint.zero
    /// It has moved the cross away from there since.
    private(set) var hasLeftRest = false

    func rested(at finger: CGPoint) {
        ended()
        (isResting, rest, hasLeftRest) = (true, finger, false)
    }

    /// The resting finger is there now; so little that it cannot be meant does not count as a move.
    func crossMoved(to finger: CGPoint, slop: CGFloat) {
        hasLeftRest = hasLeftRest || hypot(finger.x - rest.x, finger.y - rest.y) > slop
    }

    func began(at finger: CGPoint, changed: @escaping () -> Void) {
        ended()
        self.changed = changed
        rule.began(at: finger, time: CACurrentMediaTime())
        // The link keeps this alive until `ended`.
        clock = CADisplayLink(target: self, selector: #selector(tick))
        clock?.add(to: .main, forMode: .common)
    }

    func moved(to finger: CGPoint) {
        rule.moved(to: finger, time: CACurrentMediaTime())
    }

    func ended() {
        clock?.invalidate()
        clock = nil
        changed = {}
        rule.ended()
        isResting = false
        fade(in: false)
    }

    /// Puts it above the finger in the stage's window, or takes it away where the rule says so.
    func place(over stage: UIView, finger: CGPoint, reach: CGFloat) {
        guard isShown, let window = stage.window, let place = LensPlacement.place(finger: finger, reach: reach, size: OutlineLensView.size)
        else {
            fade(in: false)
            return
        }
        if window.subviews.last !== view {
            if view.superview == nil {
                view.alpha = 0
            }
            window.addSubview(view)
        }
        view.center = stage.convert(place.center, to: window)
        fade(in: true)
    }

    @objc private func tick() {
        let was = rule.isShown
        rule.tick(time: CACurrentMediaTime())
        if rule.isShown != was {
            changed()
        }
    }

    private func fade(in shows: Bool) {
        guard view.superview != nil, view.alpha != (shows ? 1 : 0) else {
            return
        }
        UIView.animate(withDuration: rule.limits.fade, delay: 0, options: .beginFromCurrentState) {
            self.view.alpha = shows ? 1 : 0
        } completion: { [view] _ in
            if view.alpha == 0 {
                view.removeFromSuperview()
            }
        }
    }
}
