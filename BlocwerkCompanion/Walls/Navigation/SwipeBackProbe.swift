import SwiftUI

/// Turns the swipe back from the left edge on for the navigation stack whose root page this sits in.
struct SwipeBackProbe: UIViewControllerRepresentable {
    /// The stack's name for its pages' own steps back (`EdgeBackSteps`).
    var stack: String?

    func makeUIViewController(context: Context) -> SwipeBackProbeController {
        let controller = SwipeBackProbeController()
        controller.stack = stack
        return controller
    }

    func updateUIViewController(_ controller: SwipeBackProbeController, context: Context) {}
}
