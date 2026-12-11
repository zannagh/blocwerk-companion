import UIKit

/// Keeps the system's swipe back from the left edge working in a stack whose navigation bar the app hides (hiding it
/// turns UIKit's own handling off). It starts only below the root page and never during a push or pop, and the page's
/// own gestures (the photo's press-and-hold lens and panel swipe, scroll views, buttons) wait for it: a touch that does
/// not start at the edge fails it at once, so they lose nothing elsewhere.
final class SwipeBackDelegate: NSObject, UIGestureRecognizerDelegate {
    /// Weak: the navigation controller keeps this delegate, not the other way round.
    weak var navigation: UINavigationController?

    /// The associated-object key that ties the delegate to its navigation controller.
    nonisolated(unsafe) private static let key = UnsafeMutableRawPointer.allocate(byteCount: 1, alignment: 1)

    /// Hands the controller's swipe back to its one delegate, made on first use and kept by the controller for as
    /// long as it lives (the recognizer holds its delegate only weakly).
    @MainActor
    static func install(on navigation: UINavigationController) {
        guard let pop = navigation.interactivePopGestureRecognizer else {
            return
        }
        let delegate: SwipeBackDelegate
        if let kept = objc_getAssociatedObject(navigation, key) as? SwipeBackDelegate {
            delegate = kept
        } else {
            delegate = SwipeBackDelegate()
            delegate.navigation = navigation
            objc_setAssociatedObject(navigation, key, delegate, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
        }
        if pop.delegate !== delegate {
            pop.delegate = delegate
        }
        pop.isEnabled = true
    }

    func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
        guard let navigation else {
            return false
        }
        // During a push or pop the swipe does nothing: it must not change the browse level either.
        if navigation.transitionCoordinator != nil {
            return false
        }
        // A page with unsaved changes asks instead of being swiped away (UIKit asks on the main thread).
        // A page with a level of its own to go back to (the boulder browser) steps back instead.
        let asked = MainActor.assumeIsolated { () -> Bool in
            guard let back = WallsLeaveGuard.back else {
                return WallsBackStep.take()
            }
            back()
            return true
        }
        if asked {
            // The drag was the swipe back: a paged view under it (the wall's pages) must not turn with it.
            MainActor.assumeIsolated { Self.cancelPaging(under: gestureRecognizer, in: navigation.view) }
            return false
        }
        return SwipeBackRule.mayBegin(pages: navigation.viewControllers.count, isTransitioning: navigation.transitionCoordinator != nil)
    }

    /// Drops the current drag of every paging scroll view between the touch and the page: disabling a recognizer
    /// cancels what it tracks, and it takes the next touch again.
    @MainActor
    static func cancelPaging(under recognizer: UIGestureRecognizer, in page: UIView) {
        var view = page.hitTest(recognizer.location(in: page), with: nil)
        while let current = view, current !== page {
            if let scroll = current as? UIScrollView, scroll.isPagingEnabled {
                scroll.panGestureRecognizer.isEnabled = false
                scroll.panGestureRecognizer.isEnabled = true
            }
            view = current.superview
        }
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
