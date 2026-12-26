import SwiftUI
import UIKit

/// The fingers on the map: one drags, two zoom around them, a tap picks, a double tap zooms in. UIKit's recognisers, since
/// SwiftUI's pinch does not say where the fingers are while they move.
struct GymMapTouches: UIViewRepresentable {
    let model: GymMapModel
    @Binding var isHeld: Bool
    let tap: (CGPoint) -> Void
    let doubleTap: (CGPoint) -> Void

    func makeCoordinator() -> GymMapTouchTarget {
        GymMapTouchTarget(self)
    }

    func makeUIView(context: Context) -> UIView {
        let view = UIView()
        let target = context.coordinator
        let pan = UIPanGestureRecognizer(target: target, action: #selector(GymMapTouchTarget.pan))
        pan.maximumNumberOfTouches = 2
        let pinch = UIPinchGestureRecognizer(target: target, action: #selector(GymMapTouchTarget.pinch))
        let twice = UITapGestureRecognizer(target: target, action: #selector(GymMapTouchTarget.doubleTap))
        twice.numberOfTapsRequired = 2
        let once = UITapGestureRecognizer(target: target, action: #selector(GymMapTouchTarget.tap))
        once.require(toFail: twice)
        for recognizer in [pan, pinch, twice, once] {
            recognizer.delegate = target
            view.addGestureRecognizer(recognizer)
        }
        return view
    }

    func updateUIView(_ view: UIView, context: Context) {
        context.coordinator.touches = self
    }
}
