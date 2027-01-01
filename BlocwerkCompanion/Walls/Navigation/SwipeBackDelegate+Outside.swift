import UIKit

extension SwipeBackDelegate {
    /// The swipe back of the page on screen, for a drag that started outside its stack (on the bottom bar's strip).
    /// The same rules as the swipe itself: a page with unsaved changes asks, a page with a level of its own steps back.
    @MainActor
    static func goBack() {
        let window = UIApplication.shared.connectedScenes
            .compactMap { ($0 as? UIWindowScene)?.keyWindow }
            .first
        guard let root = window?.rootViewController, root.presentedViewController == nil,
              let navigation = shownStack(in: root),
              let pop = navigation.interactivePopGestureRecognizer,
              let delegate = pop.delegate as? SwipeBackDelegate,
              delegate.gestureRecognizerShouldBegin(pop) else {
            return
        }
        navigation.popViewController(animated: true)
    }

    /// The innermost navigation stack whose view is in the window: other tabs' stacks are not.
    @MainActor
    private static func shownStack(in controller: UIViewController) -> UINavigationController? {
        for child in controller.children {
            if let found = shownStack(in: child) {
                return found
            }
        }
        guard let navigation = controller as? UINavigationController, navigation.viewIfLoaded?.window != nil else {
            return nil
        }
        return navigation
    }
}
