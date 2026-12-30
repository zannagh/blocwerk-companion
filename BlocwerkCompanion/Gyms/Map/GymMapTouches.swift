import SwiftUI
import UIKit

/// The fingers on the map: one drags (unless it is the page's), two zoom around them, a tap picks, a double tap zooms
/// in. UIKit's recognisers, since SwiftUI's pinch does not say where the fingers are while they move.
struct GymMapTouches: UIViewRepresentable {
    let model: any GymMapMovable
    @Binding var isHeld: Bool
    let tap: (CGPoint) -> Void
    var doubleTap: ((CGPoint) -> Void)?
    /// One finger is the page's around the map, and only two move the map. It may change while the map shows.
    var leavesOneFinger = false
    /// The map is one of the pages one swipes between: once one finger moves the map, they stay where they are.
    var isInPager = false

    func makeCoordinator() -> GymMapTouchTarget {
        GymMapTouchTarget(self)
    }

    func makeUIView(context: Context) -> UIView {
        let view = UIView()
        let target = context.coordinator
        for recognizer in recognizers(target) {
            recognizer.delegate = target
            view.addGestureRecognizer(recognizer)
        }
        return view
    }

    private func recognizers(_ target: GymMapTouchTarget) -> [UIGestureRecognizer] {
        let pan = UIPanGestureRecognizer(target: target, action: #selector(GymMapTouchTarget.pan))
        pan.minimumNumberOfTouches = leavesOneFinger ? 2 : 1
        pan.maximumNumberOfTouches = 2
        target.drag = pan
        let pinch = UIPinchGestureRecognizer(target: target, action: #selector(GymMapTouchTarget.pinch))
        let once = UITapGestureRecognizer(target: target, action: #selector(GymMapTouchTarget.tap))
        var all = [pan, pinch, once]
        if doubleTap != nil {
            let twice = UITapGestureRecognizer(target: target, action: #selector(GymMapTouchTarget.doubleTap))
            twice.numberOfTapsRequired = 2
            once.require(toFail: twice)
            all.append(twice)
        }
        if leavesOneFinger || isInPager {
            // Begins as soon as a second finger is down, so that the page stops there.
            let two = UILongPressGestureRecognizer(target: target, action: #selector(GymMapTouchTarget.twoFingers))
            two.numberOfTouchesRequired = 2
            two.minimumPressDuration = 0
            all.append(two)
        }
        return all
    }

    static func dismantleUIView(_ view: UIView, coordinator: GymMapTouchTarget) {
        coordinator.letGo()
    }

    func updateUIView(_ view: UIView, context: Context) {
        context.coordinator.touches = self
        context.coordinator.drag?.minimumNumberOfTouches = leavesOneFinger ? 2 : 1
    }
}
