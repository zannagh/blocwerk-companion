import SwiftUI

/// Seen from above: the wall along the top, the climber walking along it 2.5–3 m away.
/// `closing` adds the way back to the start, ending at the start mark.
struct FarPassDrawing: View {
    var closing = false
    private let ink = GuideInk()

    var body: some View {
        Canvas { context, size in
            let wallY = size.height * 0.18
            let walkY = size.height * 0.78
            let left = size.width * 0.12
            let right = size.width * 0.88
            context.fill(Path(CGRect(x: left - 10, y: wallY - 8, width: right - left + 20, height: 8)), with: .color(ink.wallEdge))
            var walk = Path()
            walk.move(to: CGPoint(x: left, y: walkY))
            walk.addLine(to: CGPoint(x: right, y: walkY))
            context.stroke(walk, with: .color(ink.path), style: GuideInk.dashed)
            ink.arrowHead(at: CGPoint(x: right, y: walkY), angle: .zero, in: &context)
            if closing {
                drawReturn(left: left, right: right, walkY: walkY, in: &context)
            }
            for x in [left + 20, (left + right) / 2, right - 30] {
                ink.phone(at: CGPoint(x: x, y: walkY), in: &context)
            }
            ink.measure(
                from: CGPoint(x: left - 2, y: wallY), to: CGPoint(x: left - 2, y: walkY - 6),
                label: "2.5–3 m", in: &context)
        }
        .accessibilityLabel(closing ? "Walking back along the wall to the start" : "Walking along the wall from far away")
    }

    private func drawReturn(left: CGFloat, right: CGFloat, walkY: CGFloat, in context: inout GraphicsContext) {
        var back = Path()
        back.move(to: CGPoint(x: right, y: walkY + 14))
        back.addLine(to: CGPoint(x: left, y: walkY + 14))
        context.stroke(back, with: .color(ink.path.opacity(0.6)), style: GuideInk.dashed)
        ink.arrowHead(at: CGPoint(x: left, y: walkY + 14), angle: .degrees(180), in: &context)
        let start = Path(ellipseIn: CGRect(x: left - 14, y: walkY - 4, width: 24, height: 24))
        context.stroke(start, with: .color(ink.path), style: GuideInk.line)
        context.draw(
            Text("start").font(.caption2.weight(.semibold)).foregroundStyle(ink.label),
            at: CGPoint(x: left - 2, y: walkY + 34))
    }
}
