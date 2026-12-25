import UIKit

/// The heat map between the photo and the holds.
extension HoldStageView {
    /// Weaker than on the wall's page, so that the holds' own lines win. Under a highlight the dark dims it already.
    static let heatStrength: CGFloat = 0.66

    func addHeat() {
        for view in [heatView, pickedHeat] {
            view.contentMode = .scaleToFill
            view.isUserInteractionEnabled = false
        }
    }

    func showHeat(_ state: HoldStageState) {
        heatView.image = state.heat
        heatView.alpha = state.lit == nil ? Self.heatStrength : 1
        pickedHeat.image = state.heat
    }

    func followHeat(_ viewport: StageViewport) {
        heatView.frame = viewport.frame
        pickedHeat.frame = CGRect(origin: .zero, size: viewport.size)
    }
}
