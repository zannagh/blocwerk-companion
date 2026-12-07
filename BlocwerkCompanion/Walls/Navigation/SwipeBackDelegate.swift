import UIKit

/// The Walls stack's swipe back from the left edge: the app hides the navigation bar, which turns UIKit's own off. It
/// starts only below the root page and never during a push or pop, and wins over a horizontal scroller (the wall
/// carousel) for a touch that starts at the edge; a touch away from the edge stays with the content. Where the page on
/// screen has a step of its own (`EdgeBackSteps`), the swipe takes that step instead of popping.
final class SwipeBackDelegate: NSObject, UIGestureRecognizerDelegate {
    weak var navigation: UINavigationController?
    /// The stack's name in `EdgeBackSteps`; nil where pages have no steps of their own.
    var stack: String?

    func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
        guard let navigation, navigation.viewControllers.count > 1, navigation.transitionCoordinator == nil else {
            return false
        }
        // UIKit asks on the main thread.
        if let stack, MainActor.assumeIsolated({ EdgeBackSteps.take(for: stack) }) {
            return false
        }
        return true
    }

    func gestureRecognizer(
        _ gestureRecognizer: UIGestureRecognizer, shouldBeRequiredToFailBy other: UIGestureRecognizer
    ) -> Bool {
        other.view is UIScrollView
    }
}
