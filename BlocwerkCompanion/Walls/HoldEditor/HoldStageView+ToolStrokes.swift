import SwiftUI
import UIKit

/// The lines of the tool that is under way, and of what the picked hold sits on.
extension HoldStageView {
    func showToolStrokes(_ viewport: StageViewport) {
        let base = state.showsPoints ? nil : state.pickedBase
        let strokes = HoldToolsDrawing.strokes(state.toolStep, holds: state.holds, size: viewport.size)
            + HoldToolsDrawing.base(base, size: viewport.size)
        toolLayer.sublayers = strokes.map { stroke in
            let shape = CAShapeLayer()
            shape.path = stroke.path.offsetBy(dx: viewport.origin.x, dy: viewport.origin.y).cgPath
            shape.fillColor = nil
            shape.strokeColor = UIColor(stroke.color).resolvedColor(with: traitCollection).cgColor
            shape.lineWidth = stroke.width
            shape.lineCap = .round
            shape.lineDashPattern = stroke.dash.isEmpty ? nil : stroke.dash.map { NSNumber(value: $0) }
            return shape
        }
    }
}
