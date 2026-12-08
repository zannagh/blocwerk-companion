import UIKit

/// Sits in a page of a stack and, once inside the navigation controller, makes sure that controller's swipe back is
/// handed to its `SwipeBackDelegate`. It checks again each time the page appears, in case UIKit took the swipe back
/// over again; the delegate itself is one per navigation controller, which keeps it.
final class SwipeBackProbeController: UIViewController {
    override func didMove(toParent parent: UIViewController?) {
        super.didMove(toParent: parent)
        install()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        install()
    }

    private func install() {
        if let navigation = navigationController {
            SwipeBackDelegate.install(on: navigation)
        }
    }
}
