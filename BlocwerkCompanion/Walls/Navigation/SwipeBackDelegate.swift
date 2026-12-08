import UIKit

/// Keeps the system's swipe back from the left edge working in a stack whose navigation bar the app hides (hiding it
/// turns UIKit's own handling off). It starts only below the root page and never during a push or pop, and the page's
/// own gestures (the photo's press-and-hold lens and panel swipe, scroll views, buttons) wait for it: a touch that does
/// not start at the edge fails it at once, so they lose nothing elsewhere.
final class SwipeBackDelegate: NSObject, UIGestureRecognizerDelegate {
    weak var navigation: UINavigationController?

    func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
        guard let navigation else {
            return false
        }
        return SwipeBackRule.mayBegin(pages: navigation.viewControllers.count, isTransitioning: navigation.transitionCoordinator != nil)
    }

    func gestureRecognizer(
        _ gestureRecognizer: UIGestureRecognizer, shouldBeRequiredToFailBy other: UIGestureRecognizer
    ) -> Bool {
        guard let page = navigation?.view, let view = other.view else {
            return false
        }
        return view.isDescendant(of: page)
    }
}
