import UIKit

/// Sits in the stack's root page and, once inside the navigation controller, hands the system's swipe back to
/// `SwipeBackDelegate`. Only the stack it sits in is touched; it checks again each time the page appears, in case
/// UIKit took the swipe back over again.
final class SwipeBackProbeController: UIViewController {
    private let handler = SwipeBackDelegate()

    override func didMove(toParent parent: UIViewController?) {
        super.didMove(toParent: parent)
        install()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        install()
    }

    private func install() {
        guard let navigation = navigationController, let pop = navigation.interactivePopGestureRecognizer else {
            return
        }
        handler.navigation = navigation
        pop.delegate = handler
        pop.isEnabled = true
    }
}
