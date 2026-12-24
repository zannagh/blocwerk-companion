import SwiftUI

/// The swipe to the next panel as a UIKit pan. It begins only for a drag along an axis that `PanelSwipe` steps on, so
/// every other drag on the photo, however fast, is left to the page.
struct PanelSwipeGesture: UIGestureRecognizerRepresentable {
    let isEnabled: Bool
    let allowsVertical: Bool
    /// Asked once, as the finger sets off: not under the magnifier, whose end and the swipe's come in no fixed order.
    let mayBegin: () -> Bool
    /// The way of the finger, the way it would have gone on to, and where on the screen it started.
    let ended: (_ translation: CGSize, _ predicted: CGSize, _ startX: CGFloat) -> Void

    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        var allowsVertical = false
        var mayBegin: () -> Bool = { true }

        func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
            guard let pan = gestureRecognizer as? UIPanGestureRecognizer, mayBegin() else {
                return false
            }
            let velocity = pan.velocity(in: nil)
            return allowsVertical || abs(velocity.x) > abs(velocity.y)
        }

        /// The photo's other gestures go on beside it; a page or carousel that scrolls does not.
        func gestureRecognizer(_: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer) -> Bool {
            !(other.view is UIScrollView)
        }
    }

    func makeCoordinator(converter: CoordinateSpaceConverter) -> Coordinator {
        Coordinator()
    }

    func makeUIGestureRecognizer(context: Context) -> UIPanGestureRecognizer {
        let pan = UIPanGestureRecognizer()
        pan.maximumNumberOfTouches = 1
        pan.cancelsTouchesInView = false
        pan.delegate = context.coordinator
        return pan
    }

    func updateUIGestureRecognizer(_ recognizer: UIPanGestureRecognizer, context: Context) {
        recognizer.isEnabled = isEnabled
        context.coordinator.allowsVertical = allowsVertical
        context.coordinator.mayBegin = mayBegin
    }

    func handleUIGestureRecognizerAction(_ recognizer: UIPanGestureRecognizer, context: Context) {
        guard recognizer.state == .ended else {
            return
        }
        let way = recognizer.translation(in: nil), velocity = recognizer.velocity(in: nil)
        let end = recognizer.location(in: nil)
        ended(
            CGSize(width: way.x, height: way.y),
            CGSize(width: way.x + Self.glide(velocity.x), height: way.y + Self.glide(velocity.y)),
            end.x - way.x)
    }

    /// How far a finger that lifts at this speed would have gone on: a quarter of a second, as SwiftUI's own
    /// `predictedEndTranslation` has it.
    static func glide(_ velocity: CGFloat) -> CGFloat {
        velocity / 4
    }
}
