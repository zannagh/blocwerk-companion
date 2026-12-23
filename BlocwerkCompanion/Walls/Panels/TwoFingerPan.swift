import SwiftUI

/// Two fingers moving together, beside a pinch: the way of their middle while they move, and the end (also when the
/// system takes the touches). One finger never starts it, so the page still scrolls.
struct TwoFingerPan: UIGestureRecognizerRepresentable {
    let isEnabled: Bool
    let changed: (CGSize) -> Void
    let ended: () -> Void

    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        func gestureRecognizer(_: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith _: UIGestureRecognizer) -> Bool {
            true
        }
    }

    func makeCoordinator(converter: CoordinateSpaceConverter) -> Coordinator {
        Coordinator()
    }

    func makeUIGestureRecognizer(context: Context) -> UIPanGestureRecognizer {
        let pan = UIPanGestureRecognizer()
        pan.minimumNumberOfTouches = 2
        pan.maximumNumberOfTouches = 2
        pan.delegate = context.coordinator
        pan.isEnabled = isEnabled
        return pan
    }

    func updateUIGestureRecognizer(_ recognizer: UIPanGestureRecognizer, context: Context) {
        recognizer.isEnabled = isEnabled
    }

    func handleUIGestureRecognizerAction(_ recognizer: UIPanGestureRecognizer, context: Context) {
        switch recognizer.state {
        case .began, .changed:
            let way = recognizer.translation(in: nil)
            changed(CGSize(width: way.x, height: way.y))
        case .ended, .cancelled, .failed:
            ended()
        default:
            break
        }
    }
}
