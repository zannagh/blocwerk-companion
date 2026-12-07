import UIKit

/// Sits in the stack's root page and, once inside the navigation controller, hands its swipe back to
/// `SwipeBackDelegate`. Only the stack it sits in is touched.
final class SwipeBackProbeController: UIViewController {
    private let handler = SwipeBackDelegate()
    /// The stack's name for its pages' own steps back (`EdgeBackSteps`).
    var stack: String? {
        get { handler.stack }
        set { handler.stack = newValue }
    }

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
