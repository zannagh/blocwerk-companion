import SwiftUI
import UIKit

/// All holds but the picked one, drawn once for a viewport. While a finger moves or zooms the photo the layer is only
/// transformed: redrawing hundreds of outlines takes longer than a frame.
final class HoldLayerView: UIView {
    /// How far the layer reaches past the stage on each side, as a share of it, so a pan shows holds before the redraw.
    static let margin: CGFloat = 0.25

    private var holds: [EditedHold] = []
    private var marked: [UUID] = []
    private var lit: [UUID: PanelHoldChange.Kind]?
    private var unsaved: Set<UUID> = []
    private(set) var drawn: StageViewport?

    func show(_ state: HoldStageState, viewport: StageViewport) {
        holds = state.others
        marked = state.marked
        lit = state.lit
        unsaved = state.unsaved
        drawn = viewport
        transform = .identity
        setNeedsDisplay()
    }

    override func draw(_ rect: CGRect) {
        guard let drawn, let context = UIGraphicsGetCurrentContext() else {
            return
        }
        let inset = CGPoint(x: (bounds.width - drawn.view.width) / 2, y: (bounds.height - drawn.view.height) / 2)
        let photo = drawn.frame.offsetBy(dx: inset.x, dy: inset.y)
        if let lit {
            let marks = holds.compactMap { hold in lit[hold.id].map { HoldChangeMark(kind: $0, path: Self.path(hold, on: photo)) } }
            HoldHighlightDrawing.draw(marks, photo: photo, in: context, rect: rect)
        }
        // Under a highlight the holds' own lines step back, but for the reader's unsaved ones.
        for hold in holds where lit == nil || marked.contains(hold.id) || (unsaved.contains(hold.id) && lit?[hold.id] == nil) {
            let path = Self.path(hold, on: photo)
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

    private static func path(_ hold: EditedHold, on photo: CGRect) -> Path {
        HoldOutline.path(hold, in: photo.size).offsetBy(dx: photo.minX, dy: photo.minY)
    }
}
