import SwiftUI

/// Left, from above: the phone inside a recess, filming its walls from the opposite side.
/// Right, from the side: the phone below an overhang, tilted up at its underside.
struct SpecialAreasDrawing: View {
    private let ink = GuideInk()

    var body: some View {
        Canvas { context, size in
            let half = size.width / 2
            drawRecess(in: CGRect(x: 8, y: 8, width: half - 16, height: size.height - 16), context: &context)
            drawOverhang(in: CGRect(x: half + 8, y: 8, width: half - 16, height: size.height - 16), context: &context)
        }
        .accessibilityLabel("Filming a recess from inside it and an overhang from below")
    }

    private func drawRecess(in area: CGRect, context: inout GraphicsContext) {
        let inner = CGRect(x: area.midX - area.width * 0.18, y: area.minY, width: area.width * 0.36, height: area.height * 0.7)
        var walls = Path()
        walls.move(to: CGPoint(x: area.minX, y: inner.maxY))
        walls.addLine(to: CGPoint(x: inner.minX, y: inner.maxY))
        walls.addLine(to: CGPoint(x: inner.minX, y: inner.minY))
        walls.addLine(to: CGPoint(x: inner.maxX, y: inner.minY))
        walls.addLine(to: CGPoint(x: inner.maxX, y: inner.maxY))
        walls.addLine(to: CGPoint(x: area.maxX, y: inner.maxY))
        context.stroke(walls, with: .color(ink.wallEdge), style: StrokeStyle(lineWidth: 5, lineCap: .round, lineJoin: .round))
        ink.phone(at: CGPoint(x: inner.maxX - 12, y: inner.midY), angle: .degrees(-90), in: &context)
        context.draw(
            Text("recess, from inside").font(.caption2.weight(.semibold)).foregroundStyle(ink.label),
            at: CGPoint(x: area.midX, y: area.maxY - 4), anchor: .bottom)
    }

    private func drawOverhang(in area: CGRect, context: inout GraphicsContext) {
        var wall = Path()
        let foot = CGPoint(x: area.minX + area.width * 0.2, y: area.maxY - 16)
        let knee = CGPoint(x: area.minX + area.width * 0.2, y: area.midY)
        let lip = CGPoint(x: area.maxX - 4, y: area.minY + 4)
        wall.move(to: foot)
        wall.addLine(to: knee)
        wall.addLine(to: lip)
        context.stroke(wall, with: .color(ink.wallEdge), style: StrokeStyle(lineWidth: 5, lineCap: .round, lineJoin: .round))
        var floor = Path()
        floor.move(to: CGPoint(x: area.minX, y: foot.y))
        floor.addLine(to: CGPoint(x: area.maxX, y: foot.y))
        context.stroke(floor, with: .color(ink.label.opacity(0.5)), lineWidth: 1)
        ink.phone(at: CGPoint(x: area.minX + area.width * 0.68, y: area.maxY - 44), angle: .degrees(-35), in: &context)
        context.draw(
            Text("overhang, from below").font(.caption2.weight(.semibold)).foregroundStyle(ink.label),
            at: CGPoint(x: area.midX, y: area.maxY - 4), anchor: .bottom)
    }
}
