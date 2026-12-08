import SwiftUI

/// What the tools draw over the photo: the cut while it is drawn, and a preview's outlines (the merged hold; a split's
/// larger part solid and the smaller dashed).
enum HoldToolsDrawing {
    static func draw(_ step: HoldToolsModel.Step, in context: inout GraphicsContext, size: CGSize) {
        switch step {
        case .drawing(_, let stroke), .split(_, let stroke, _):
            var line = Path()
            line.addLines(stroke.map { point($0, size) })
            context.stroke(line, with: .color(.bwAccent), style: StrokeStyle(lineWidth: 3, lineCap: .round, dash: [6, 4]))
            if case .split(_, _, let preview) = step {
                outline(preview.larger, in: &context, size: size, dash: [])
                outline(preview.smaller, in: &context, size: size, dash: [5, 3])
            }
        case .merge(_, _, let preview):
            outline(preview.outline, in: &context, size: size, dash: [])
        default:
            break
        }
    }

    private static func outline(_ outline: HoldToolOutline?, in context: inout GraphicsContext, size: CGSize, dash: [CGFloat]) {
        guard let outline, outline.outer.count >= 3 else {
            return
        }
        var path = Path()
        path.addLines(outline.outer.map { point($0, size) })
        path.closeSubpath()
        context.stroke(path, with: .color(.yellow), style: StrokeStyle(lineWidth: 2.5, dash: dash))
    }

    private static func point(_ p: NormalizedPoint, _ size: CGSize) -> CGPoint {
        CGPoint(x: p.x * size.width, y: p.y * size.height)
    }
}
