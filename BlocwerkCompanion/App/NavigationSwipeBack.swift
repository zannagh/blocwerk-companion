import UIKit

/// The app hides the navigation bar on its stacks, which turns UIKit's swipe back from the left edge off; this turns it
/// on again below the root page, and lets it win over a horizontal scroller (the wall carousel) for a touch that
/// starts at the edge. A touch away from the edge stays with the content.
extension UINavigationController: @retroactive UIGestureRecognizerDelegate {
    override open func viewDidLoad() {
        super.viewDidLoad()
        interactivePopGestureRecognizer?.delegate = self
    }

    public func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
        gestureRecognizer != interactivePopGestureRecognizer || viewControllers.count > 1
    }

    public func gestureRecognizer(
        _ gestureRecognizer: UIGestureRecognizer, shouldBeRequiredToFailBy other: UIGestureRecognizer
    ) -> Bool {
        gestureRecognizer == interactivePopGestureRecognizer && other.view is UIScrollView
    }
}
