import CoreGraphics

/// The picked hold's arrows go along with it, unlike the others' notches on their layer.
extension HoldStageView {
    func showPickedPull(_ viewport: StageViewport) {
        showAimMarks(viewport)
        let hold = state.showsPulls || state.directing != nil || state.aim != nil ? state.picked : nil
        pullArrow.show(hold.map { Self.arrows(of: $0, size: viewport.size) } ?? [], at: viewport.origin)
    }

    /// Under "Pull", a dot in each hold's middle to drag from; under "Squeeze", every axis but the picked hold's.
    private func showAimMarks(_ viewport: StageViewport) {
        let size = viewport.size
        let saved = state.aim == nil ? [] : state.holds.filter { !$0.isNew }
        let dots = state.aim == .pull ? saved.map { CGPoint(x: $0.x * size.width, y: $0.y * size.height) } : []
        let axes: [HoldArrow] = state.aim == .squeeze ? saved.filter { $0.id != state.selectedId }.flatMap { hold -> [HoldArrow] in
            let axis = hold.squeeze.flatMap {
                HoldArrowGeometry.squeeze(x: hold.x, y: hold.y, radius: hold.radius, axis: $0, size: size)
            }
            return [axis?.first, axis?.second].compactMap(\.self)
        } : []
        pullArrow.showMarks(dots: dots, axes: axes, at: viewport.origin)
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
