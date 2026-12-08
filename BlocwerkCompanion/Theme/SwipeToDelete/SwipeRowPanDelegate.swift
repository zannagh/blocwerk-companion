import UIKit

/// Lets the row's pan start only for a sideways drag that `SwipeRowMath` allows, and makes scroll views (the page,
/// a paging carousel around it) wait until it has failed, so a sideways drag on the row opens its bin rather than
/// turning the page.
final class SwipeRowPanDelegate: NSObject, UIGestureRecognizerDelegate {
    var isOpen = false

    func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
        guard let pan = gestureRecognizer as? UIPanGestureRecognizer else {
            return false
        }
        let now = pan.location(in: nil)
        let moved = pan.translation(in: nil)
        let velocity = pan.velocity(in: nil)
        return SwipeRowMath.mayBegin(
            startX: now.x - moved.x, velocity: CGVector(dx: velocity.x, dy: velocity.y), isOpen: isOpen)
    }

    func gestureRecognizer(
        _ gestureRecognizer: UIGestureRecognizer, shouldBeRequiredToFailBy other: UIGestureRecognizer
    ) -> Bool {
        other.view is UIScrollView
    }
}
