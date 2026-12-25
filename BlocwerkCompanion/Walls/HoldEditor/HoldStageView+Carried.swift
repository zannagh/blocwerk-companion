import SwiftUI
import UIKit

/// What sits on the dragged hold moves with it: left out of the holds' layer and drawn as one path.
extension HoldStageView {
    func showCarried(_ viewport: StageViewport) {
        let path = CGMutablePath()
        for hold in state.holds where state.carried.contains(hold.id) {
            let outline = HoldOutline.path(hold, in: viewport.size).offsetBy(dx: viewport.origin.x, dy: viewport.origin.y)
            path.addPath(outline.cgPath)
        }
        carriedLayer.path = path.isEmpty ? nil : path
        carriedLayer.fillColor = nil
        carriedLayer.strokeColor = UIColor(Color.bwAccent).resolvedColor(with: traitCollection).cgColor
        carriedLayer.lineWidth = 1.5
    }
}
