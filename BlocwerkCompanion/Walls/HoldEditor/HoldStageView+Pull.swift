import CoreGraphics

/// The picked hold's arrows go along with it, unlike the others' notches on their layer.
extension HoldStageView {
    func showPickedPull(_ viewport: StageViewport) {
        let hold = state.showsPulls || state.directing != nil ? state.picked : nil
        pullArrow.show(hold.map { Self.arrows(of: $0, size: viewport.size) } ?? [], at: viewport.origin)
    }

    /// The pull arrow and the two of the squeeze, as far as the hold has them.
    static func arrows(of hold: EditedHold, size: CGSize) -> [HoldArrow] {
        let pull = hold.pull.flatMap {
            HoldArrowGeometry.pull(x: hold.x, y: hold.y, radius: hold.radius, pull: $0, size: size)
        }
        let squeeze = hold.squeeze.flatMap {
            HoldArrowGeometry.squeeze(x: hold.x, y: hold.y, radius: hold.radius, axis: $0, size: size)
        }
        return [pull, squeeze?.first, squeeze?.second].compactMap(\.self)
    }
}
