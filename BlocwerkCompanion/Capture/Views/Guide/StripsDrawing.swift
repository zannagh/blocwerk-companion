import SwiftUI

/// The wall from the front with the strip path: rows across, each frame overlapping the last by
/// half; beside it, from above, the phone at 0.8–1.2 m straight on and then 30° from the side.
struct StripsDrawing: View {
    private let ink = GuideInk()

    var body: some View {
        Canvas { context, size in
            let wall = CGRect(x: 8, y: 8, width: size.width * 0.58, height: size.height - 16)
            drawWall(wall, in: &context)
            drawPath(in: wall, context: &context)
            drawFromAbove(in: CGRect(x: wall.maxX + 14, y: 8, width: size.width - wall.maxX - 22, height: size.height - 16), context: &context)
        }
        .accessibilityLabel("Horizontal strips across the wall, straight on and then from the side")
    }

    private func drawWall(_ wall: CGRect, in context: inout GraphicsContext) {
        context.fill(Path(roundedRect: wall, cornerRadius: 4), with: .color(ink.wall))
        context.stroke(Path(roundedRect: wall, cornerRadius: 4), with: .color(ink.wallEdge), lineWidth: 1)
        for index in 0..<14 {
            let x = wall.minX + wall.width * CGFloat((index * 37) % 100) / 100
            let y = wall.minY + wall.height * CGFloat((index * 61) % 100) / 100
            context.fill(Path(ellipseIn: CGRect(x: x, y: y, width: 6, height: 5)), with: .color(ink.hold))
        }
    }

    private func drawPath(in wall: CGRect, context: inout GraphicsContext) {
        let rows = 3
        let frame = CGSize(width: wall.width * 0.3, height: wall.height / CGFloat(rows) * 0.8)
        var path = Path()
        for row in 0..<rows {
            let y = wall.minY + wall.height * (CGFloat(row) + 0.5) / CGFloat(rows)
            let (from, to) = row.isMultiple(of: 2) ? (wall.minX + 14, wall.maxX - 14) : (wall.maxX - 14, wall.minX + 14)
            if row == 0 {
                path.move(to: CGPoint(x: from, y: y))
            } else {
                path.addLine(to: CGPoint(x: from, y: y))
            }
            path.addLine(to: CGPoint(x: to, y: y))
        }
        context.stroke(path, with: .color(ink.path), style: GuideInk.line)
        if let last = path.currentPoint {
            ink.arrowHead(at: last, angle: .zero, in: &context)
        }
        // Two frames of the first row, half overlapping.
        for step in 0..<2 {
            let x = wall.minX + 6 + CGFloat(step) * frame.width / 2
            let y = wall.minY + wall.height / CGFloat(rows) / 2 - frame.height / 2
            let rect = Path(roundedRect: CGRect(origin: CGPoint(x: x, y: y), size: frame), cornerRadius: 3)
            context.stroke(rect, with: .color(ink.phone.opacity(0.7)), style: StrokeStyle(lineWidth: 1.2, dash: [3, 2]))
        }
    }

    private func drawFromAbove(in area: CGRect, context: inout GraphicsContext) {
        context.fill(Path(CGRect(x: area.minX, y: area.minY, width: area.width, height: 6)), with: .color(ink.wallEdge))
        let straight = CGPoint(x: area.minX + area.width * 0.3, y: area.minY + area.height * 0.55)
        let side = CGPoint(x: area.minX + area.width * 0.72, y: area.minY + area.height * 0.62)
        ink.phone(at: straight, in: &context)
        ink.phone(at: side, angle: .degrees(-30), in: &context)
        ink.measure(
            from: CGPoint(x: area.minX + 4, y: area.minY + 6), to: CGPoint(x: area.minX + 4, y: straight.y),
            label: "0.8–1.2 m", in: &context)
        context.draw(
            Text("30°").font(.caption2.weight(.semibold)).foregroundStyle(ink.label),
            at: CGPoint(x: side.x + 4, y: side.y + 18))
    }
}
