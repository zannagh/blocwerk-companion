import UIKit

/// Bringing into sight what is worked on: the picked hold, or the spot of an undone or redone step.
extension HoldStageView {
    func bringPickedIntoSight() {
        // On the way somewhere already: from where that ends, not from a spot in between.
        guard !isDragging, var from = flightTarget ?? viewport, let hold = state.picked else {
            return
        }
        from.obscuredTop = state.obscuredTop
        from.obscuredBottom = state.obscuredBottom
        let box = HoldOutline.box(hold)
        let target = from.flying(to: box, small: state.smallHold)
        if state.obscuredBottom > 0 ? target != from : from.needsFlight(to: box, small: state.smallHold) {
            fly(to: target)
        }
    }

    /// Only moves the photo, and only when the spot is beside it or under a card.
    func bringIntoSight(_ spot: CGPoint) {
        guard !isDragging, var from = flightTarget ?? viewport else {
            return
        }
        from.obscuredTop = state.obscuredTop
        from.obscuredBottom = state.obscuredBottom
        // A box without a size is never too small, so nothing zooms.
        let box = CGRect(origin: spot, size: .zero)
        if from.needsFlight(to: box, small: 0) {
            fly(to: from.flying(to: box, small: 0))
        }
    }
}
