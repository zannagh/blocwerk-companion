import SwiftUI

/// `PanelPressRecognizer` as a SwiftUI gesture. Points are in the space of the view it is on.
struct PanelPressGesture: UIGestureRecognizerRepresentable {
    var holdTime = PanelPressRecognizer.holdTime
    let down: () -> Void
    let moved: (CGPoint) -> Void
    let held: () -> Void
    let up: () -> Void

    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        let converter: CoordinateSpaceConverter

        init(converter: CoordinateSpaceConverter) {
            self.converter = converter
        }

        /// The view's own gestures (on the photo: tap, zoom, pull, swipe to the next panel) go on beside it; a scroll does not.
        func gestureRecognizer(_: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer) -> Bool {
            !(other.view is UIScrollView)
        }
    }

    func makeCoordinator(converter: CoordinateSpaceConverter) -> Coordinator {
        Coordinator(converter: converter)
    }

    func makeUIGestureRecognizer(context: Context) -> PanelPressRecognizer {
        let press = PanelPressRecognizer()
        press.delegate = context.coordinator
        press.cancelsTouchesInView = false
        return press
    }

    func updateUIGestureRecognizer(_ recognizer: PanelPressRecognizer, context: Context) {
        let converter = context.coordinator.converter
        recognizer.holdTime = holdTime
        recognizer.onDown = down
        recognizer.onMove = { moved(converter.localLocation) }
        recognizer.onHold = held
        recognizer.onUp = up
    }
}
