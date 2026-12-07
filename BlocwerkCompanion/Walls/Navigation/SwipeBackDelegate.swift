import UIKit

/// The Walls stack's swipe back from the left edge: the app hides the navigation bar, which turns UIKit's own off. It
/// starts only below the root page and never during a push or pop, and wins over a horizontal scroller (the wall
/// carousel) for a touch that starts at the edge; a touch away from the edge stays with the content.
final class SwipeBackDelegate: NSObject, UIGestureRecognizerDelegate {
    weak var navigation: UINavigationController?

    func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
        guard let navigation else {
            return false
        }
        return navigation.viewControllers.count > 1 && navigation.transitionCoordinator == nil
    }

    func gestureRecognizer(
        _ gestureRecognizer: UIGestureRecognizer, shouldBeRequiredToFailBy other: UIGestureRecognizer
    ) -> Bool {
        other.view is UIScrollView
    }
}
