/// The picked hold's arrow goes along with it, unlike the others' notches on their layer.
extension HoldStageView {
    func showPickedPull(_ viewport: StageViewport) {
        let arrow = state.showsPulls ? state.picked.flatMap { hold in
            hold.pull.flatMap {
                HoldArrowGeometry.pull(x: hold.x, y: hold.y, radius: hold.radius, pull: $0, size: viewport.size)
            }
        } : nil
        pullArrow.show(arrow, at: viewport.origin)
    }
}
