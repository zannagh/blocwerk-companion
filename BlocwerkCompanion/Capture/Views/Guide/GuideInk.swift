import SwiftUI

/// The colours and strokes the guide's drawings share, so they read in light and dark.
struct GuideInk {
    let wall: Color = .bwTextSecondary.opacity(0.18)
    let wallEdge: Color = .bwTextSecondary
    let path: Color = .bwAccent
    let phone: Color = .bwTextHeading
    let label: Color = .bwTextSecondary
    let hold: Color = .bwAccent.opacity(0.55)

    static let line = StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round)
    static let dashed = StrokeStyle(lineWidth: 2, lineCap: .round, dash: [6, 5])

    /// A phone from above: a small rounded bar, turned to face `angle` (0 = up the drawing).
    func phone(at point: CGPoint, angle: Angle = .zero, in context: inout GraphicsContext) {
        var copy = context
        copy.translateBy(x: point.x, y: point.y)
        copy.rotate(by: angle)
        let body = Path(roundedRect: CGRect(x: -11, y: -4, width: 22, height: 8), cornerRadius: 3)
        copy.fill(body, with: .color(phone))
        var view = Path()
        view.move(to: CGPoint(x: -9, y: -6))
        view.addLine(to: CGPoint(x: -22, y: -34))
        view.move(to: CGPoint(x: 9, y: -6))
        view.addLine(to: CGPoint(x: 22, y: -34))
        copy.stroke(view, with: .color(path.opacity(0.6)), style: StrokeStyle(lineWidth: 1.5, dash: [3, 3]))
    }

    /// A distance between two points with a short label.
    func measure(from a: CGPoint, to b: CGPoint, label text: String, in context: inout GraphicsContext) {
        var line = Path()
        line.move(to: a)
        line.addLine(to: b)
        context.stroke(line, with: .color(label), style: StrokeStyle(lineWidth: 1, dash: [2, 3]))
        let middle = CGPoint(x: (a.x + b.x) / 2 + 6, y: (a.y + b.y) / 2)
        context.draw(Text(text).font(.caption2.weight(.semibold)).foregroundStyle(label), at: middle, anchor: .leading)
    }

    /// An arrow head at `tip`, pointing along `angle`.
    func arrowHead(at tip: CGPoint, angle: Angle, in context: inout GraphicsContext) {
        var head = Path()
        let size: CGFloat = 8
        for side in [-0.5, 0.5] {
            let a = angle.radians + .pi + side
            head.move(to: tip)
            head.addLine(to: CGPoint(x: tip.x + cos(a) * size, y: tip.y + sin(a) * size))
        }
        context.stroke(head, with: .color(path), style: Self.line)
    }
}
