import SwiftUI

/// The row's sideways drag as a SwiftUI gesture: reports the translation while it moves, the translation and speed
/// when it ends, and a cancel when the system takes the touch (a scroll, the swipe back).
struct SwipeRowPan: UIGestureRecognizerRepresentable {
    let isOpen: Bool
    let changed: (CGFloat) -> Void
    let ended: (_ translation: CGFloat, _ velocity: CGFloat) -> Void
    let cancelled: () -> Void

    func makeCoordinator(converter: CoordinateSpaceConverter) -> SwipeRowPanDelegate {
        SwipeRowPanDelegate()
    }

    func makeUIGestureRecognizer(context: Context) -> UIPanGestureRecognizer {
        let pan = UIPanGestureRecognizer()
        pan.delegate = context.coordinator
        return pan
    }

    func updateUIGestureRecognizer(_ recognizer: UIPanGestureRecognizer, context: Context) {
        context.coordinator.isOpen = isOpen
    }

    func handleUIGestureRecognizerAction(_ recognizer: UIPanGestureRecognizer, context: Context) {
        let translation = recognizer.translation(in: nil).x
        switch recognizer.state {
        case .changed:
            changed(translation)
        case .ended:
            ended(translation, recognizer.velocity(in: nil).x)
        case .cancelled, .failed:
            cancelled()
        default:
            break
        }
    }
}
