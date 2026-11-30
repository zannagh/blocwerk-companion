import SwiftUI

/// Moving: slide the phone along the wall (three parallel phones, a step every two seconds),
/// not swing it from one spot (a fan of views, crossed out).
struct SidewaysDrawing: View {
    private let ink = GuideInk()

    var body: some View {
        Canvas { context, size in
            let wallY: CGFloat = 12
            context.fill(Path(CGRect(x: 8, y: wallY - 6, width: size.width - 16, height: 6)), with: .color(ink.wallEdge))
            let y = size.height * 0.62
            let left = size.width * 0.08
            let spacing = size.width * 0.14
            for step in 0..<3 {
                ink.phone(at: CGPoint(x: left + 14 + CGFloat(step) * spacing, y: y), in: &context)
            }
            var slide = Path()
            slide.move(to: CGPoint(x: left, y: y + 18))
            slide.addLine(to: CGPoint(x: left + 3 * spacing, y: y + 18))
            context.stroke(slide, with: .color(ink.path), style: GuideInk.line)
            ink.arrowHead(at: CGPoint(x: left + 3 * spacing, y: y + 18), angle: .zero, in: &context)
            label("slide: 1 step / 2 s", at: CGPoint(x: left + 1.5 * spacing, y: size.height - 6), in: &context)
            drawSwing(at: CGPoint(x: size.width * 0.75, y: y), width: size.width, height: size.height, in: &context)
        }
        .accessibilityLabel("Slide the phone sideways, don't swing it")
    }

    private func drawSwing(at centre: CGPoint, width: CGFloat, height: CGFloat, in context: inout GraphicsContext) {
        for degrees in [-35.0, 0, 35] {
            ink.phone(at: centre, angle: .degrees(degrees), in: &context)
        }
        var cross = Path()
        cross.move(to: CGPoint(x: centre.x - 26, y: centre.y - 40))
        cross.addLine(to: CGPoint(x: centre.x + 26, y: centre.y + 12))
        cross.move(to: CGPoint(x: centre.x + 26, y: centre.y - 40))
        cross.addLine(to: CGPoint(x: centre.x - 26, y: centre.y + 12))
        context.stroke(cross, with: .color(.bwDangerText), style: StrokeStyle(lineWidth: 3, lineCap: .round))
        label("don't swing", at: CGPoint(x: centre.x, y: height - 6), in: &context)
    }

    private func label(_ text: String, at point: CGPoint, in context: inout GraphicsContext) {
        context.draw(Text(text).font(.caption2.weight(.semibold)).foregroundStyle(ink.label), at: point, anchor: .bottom)
    }
}
