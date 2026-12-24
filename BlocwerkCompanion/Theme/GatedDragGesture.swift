import SwiftUI

/// A one-finger drag that takes the touch only where it has something to drag: asked with the spot the finger came down
/// on. Every other drag, however fast, is left to the page. Points are in the space of the view it is on.
struct GatedDragGesture: UIGestureRecognizerRepresentable {
    let mayBegin: (_ start: CGPoint) -> Bool
    let changed: (_ start: CGPoint, _ now: CGPoint) -> Void
    /// The finger is up (`true`), or the system took the touch.
    let ended: (_ finished: Bool) -> Void

    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        let converter: CoordinateSpaceConverter
        var mayBegin: (CGPoint) -> Bool = { _ in false }
        /// Where the finger came down: the pan itself is only known some way further on.
        private(set) var start = CGPoint.zero

        init(converter: CoordinateSpaceConverter) {
            self.converter = converter
        }

        func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
            if gestureRecognizer.numberOfTouches == 0 {
                start = converter.convert(globalPoint: touch.location(in: nil))
            }
            return true
        }

        func gestureRecognizerShouldBegin(_: UIGestureRecognizer) -> Bool {
            mayBegin(start)
        }

        /// A pinch goes on beside it; a page that scrolls does not.
        func gestureRecognizer(_: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer) -> Bool {
            !(other.view is UIScrollView)
        }
    }

    func makeCoordinator(converter: CoordinateSpaceConverter) -> Coordinator {
        Coordinator(converter: converter)
    }

    func makeUIGestureRecognizer(context: Context) -> UIPanGestureRecognizer {
        let pan = UIPanGestureRecognizer()
        pan.maximumNumberOfTouches = 1
        pan.delegate = context.coordinator
        return pan
    }

    func updateUIGestureRecognizer(_ recognizer: UIPanGestureRecognizer, context: Context) {
        context.coordinator.mayBegin = mayBegin
    }

    func handleUIGestureRecognizerAction(_ recognizer: UIPanGestureRecognizer, context: Context) {
        switch recognizer.state {
        case .began, .changed:
            changed(context.coordinator.start, context.converter.localLocation)
        case .ended:
            ended(true)
        case .cancelled, .failed:
            ended(false)
        default:
            break
        }
    }
}
