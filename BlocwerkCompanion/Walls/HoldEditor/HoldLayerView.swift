import SwiftUI
import UIKit

/// All holds but the picked one, drawn once for a viewport. While a finger moves or zooms the photo the layer is only
/// transformed: redrawing hundreds of outlines takes longer than a frame.
final class HoldLayerView: UIView {
    /// How far the layer reaches past the stage on each side, as a share of it, so a pan shows holds before the redraw.
    static let margin: CGFloat = 0.25

    private var holds: [EditedHold] = []
    private var marked: [UUID] = []
    private(set) var drawn: StageViewport?

    func show(_ holds: [EditedHold], marked: [UUID], viewport: StageViewport) {
        self.holds = holds
        self.marked = marked
        drawn = viewport
        transform = .identity
        setNeedsDisplay()
    }

    override func draw(_ rect: CGRect) {
        guard let drawn, let context = UIGraphicsGetCurrentContext() else {
            return
        }
        let inset = CGPoint(x: (bounds.width - drawn.view.width) / 2, y: (bounds.height - drawn.view.height) / 2)
        let size = drawn.size
        for hold in holds {
            let path = HoldOutline.path(hold, in: size).offsetBy(dx: drawn.origin.x + inset.x, dy: drawn.origin.y + inset.y)
            guard path.boundingRect.intersects(rect) else {
                continue
            }
            let stroke = marked.contains(hold.id) ? Color.orange : HoldPalette.stroke(hold.color)
            context.addPath(path.cgPath)
            context.setFillColor(UIColor(HoldPalette.fill(hold.color, alpha: 0.2)).cgColor)
            context.fillPath()
            context.addPath(path.cgPath)
            context.setStrokeColor(UIColor(stroke).cgColor)
            context.setLineWidth(1.5)
            context.setLineDash(phase: 0, lengths: hold.isNew ? [5, 3] : [])
            context.strokePath()
        }
    }
}
