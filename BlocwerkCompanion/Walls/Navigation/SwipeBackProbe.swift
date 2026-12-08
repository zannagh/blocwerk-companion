import SwiftUI

/// Turns the system's swipe back from the left edge on for the navigation stack whose root page this sits in.
struct SwipeBackProbe: UIViewControllerRepresentable {
    func makeUIViewController(context: Context) -> SwipeBackProbeController {
        SwipeBackProbeController()
    }

    func updateUIViewController(_ controller: SwipeBackProbeController, context: Context) {}
}
