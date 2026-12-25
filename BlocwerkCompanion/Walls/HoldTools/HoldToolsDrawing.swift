import SwiftUI

/// What the tools draw over the photo: the cut while it is drawn, and a preview's outlines (the merged hold; a split's
/// larger part solid and the smaller dashed), and the second hold picked for a virtual one.
enum HoldToolsDrawing {
    static func strokes(_ step: HoldToolsModel.Step, holds: [EditedHold] = [], size: CGSize) -> [HoldToolStroke] {
        switch step {
        case .drawing(_, let stroke):
            return [cut(stroke, size)]
        case .split(_, let stroke, let preview):
            return [cut(stroke, size)] + [outline(preview.larger, size, dash: []), outline(preview.smaller, size, dash: [5, 3])].compactMap(\.self)
        case .merge(_, _, let preview):
            return [outline(preview.outline, size, dash: [])].compactMap(\.self)
        case .makingReal(_, let second?), .joiningVirtual(_, let second):
            return holds.filter { $0.id == second }.map { picked($0, size) }
        default:
            return []
        }
    }

    /// The hold the picked one sits on, dashed.
    static func base(_ hold: EditedHold?, size: CGSize) -> [HoldToolStroke] {
        hold.map { [HoldToolStroke(path: HoldOutline.path($0, in: size), color: .bwAccent, width: 2, dash: [6, 4])] } ?? []
    }

    /// Like the picked hold's outline, a virtual one's dashed.
    private static func picked(_ hold: EditedHold, _ size: CGSize) -> HoldToolStroke {
        let dash = HoldOutline.dash(hold, in: size)
        return HoldToolStroke(path: HoldOutline.path(hold, in: size), color: .bwAccent, width: 3, dash: dash)
    }

    private static func cut(_ stroke: [NormalizedPoint], _ size: CGSize) -> HoldToolStroke {
        var line = Path()
        line.addLines(stroke.map { point($0, size) })
        return HoldToolStroke(path: line, color: .bwAccent, width: 3, dash: [6, 4])
    }

    private static func outline(_ outline: HoldToolOutline?, _ size: CGSize, dash: [CGFloat]) -> HoldToolStroke? {
        guard let outline, outline.outer.count >= 3 else {
            return nil
        }
        var path = Path()
        path.addLines(outline.outer.map { point($0, size) })
        path.closeSubpath()
        return HoldToolStroke(path: path, color: .yellow, width: 2.5, dash: dash)
    }

    private static func point(_ p: NormalizedPoint, _ size: CGSize) -> CGPoint {
        CGPoint(x: p.x * size.width, y: p.y * size.height)
    }
}
