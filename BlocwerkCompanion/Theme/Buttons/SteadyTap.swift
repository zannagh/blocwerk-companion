import SwiftUI

/// `SteadyTapRecognizer` as a SwiftUI gesture.
struct SteadyTap: UIGestureRecognizerRepresentable {
    let press: (Bool) -> Void
    let fire: () -> Void

    func makeUIGestureRecognizer(context: Context) -> SteadyTapRecognizer {
        SteadyTapRecognizer()
    }

    func updateUIGestureRecognizer(_ recognizer: SteadyTapRecognizer, context: Context) {
        recognizer.onPress = press
    }

    func handleUIGestureRecognizerAction(_ recognizer: SteadyTapRecognizer, context: Context) {
        if recognizer.state == .ended {
            fire()
        }
    }
}
