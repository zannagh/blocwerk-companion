import SwiftUI

/// Fits a drawing (millimetres, y pointing down) into a square canvas with a margin, the way the web's SVG viewBox does.
struct DiagramTransform {
    private let minX: Double
    private let minY: Double
    private let scale: Double
    private let offset: CGPoint

    /// `margin` is the share of the drawing's longer side kept free all round.
    init(points: [CutPoint2], margin: Double, size: CGSize) {
        let xs = points.map(\.x)
        let ys = points.map(\.y)
        let width = (xs.max() ?? 0) - (xs.min() ?? 0)
        let height = (ys.max() ?? 0) - (ys.min() ?? 0)
        let pad = max(width, height, 1) * margin
        let boxW = width + 2 * pad
        let boxH = height + 2 * pad
        scale = min(size.width / boxW, size.height / boxH)
        minX = (xs.min() ?? 0) - pad
        minY = (ys.min() ?? 0) - pad
        offset = CGPoint(x: (size.width - boxW * scale) / 2, y: (size.height - boxH * scale) / 2)
    }

    func map(_ point: CutPoint2) -> CGPoint {
        CGPoint(x: offset.x + (point.x - minX) * scale, y: offset.y + (point.y - minY) * scale)
    }

    func path(_ points: [CutPoint2], closed: Bool = true) -> Path {
        var path = Path()
        for (index, point) in points.enumerated() {
            index == 0 ? path.move(to: map(point)) : path.addLine(to: map(point))
        }
        if closed {
            path.closeSubpath()
        }
        return path
    }
}
