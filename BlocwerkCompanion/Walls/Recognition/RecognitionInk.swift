import SwiftUI

/// How the live view's lines look. Every line has a dark edge, so it reads on pale and on dark holds alike.
enum RecognitionInk {
    static let dark = Color(red: 0.05, green: 0.05, blue: 0.12)
    static let lead = Color(red: 0.81, green: 0.17, blue: 0.29)
    static let guess = Color(red: 1, green: 0.91, blue: 0.72)

    static func cased(_ context: GraphicsContext, _ path: Path, width: Double, color: Color) {
        let style = StrokeStyle(lineWidth: width + 2.6, lineCap: .round, lineJoin: .round)
        context.stroke(path, with: .color(dark.opacity(0.66)), style: style)
        context.stroke(path, with: .color(color), style: StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round))
    }

    /// The four corners of a box, as brackets.
    static func corners(_ box: CGRect, length: Double) -> Path {
        let way = min(length, box.width * 0.36, box.height * 0.36)
        var path = Path()
        for (x, dx) in [(box.minX, way), (box.maxX, -way)] {
            for (y, dy) in [(box.minY, way), (box.maxY, -way)] {
                path.move(to: CGPoint(x: x + dx, y: y))
                path.addLine(to: CGPoint(x: x, y: y))
                path.addLine(to: CGPoint(x: x, y: y + dy))
            }
        }
        return path
    }

    static func closed(_ points: [CGPoint]) -> Path {
        var path = Path()
        path.addLines(points)
        path.closeSubpath()
        return path
    }

    /// The shaft and head, grown to `share` of its length.
    static func arrow(_ arrow: RecognitionArrow, share: Double, scale: Double) -> (shaft: Path, head: Path) {
        let tip = CGPoint(
            x: arrow.start.x + (arrow.tip.x - arrow.start.x) * share, y: arrow.start.y + (arrow.tip.y - arrow.start.y) * share)
        let length = max(hypot(tip.x - arrow.start.x, tip.y - arrow.start.y), .ulpOfOne)
        let (dx, dy) = ((tip.x - arrow.start.x) / length, (tip.y - arrow.start.y) / length)
        let head = min(6.4 * scale, length * 0.6)
        var shaft = Path()
        shaft.move(to: arrow.start)
        shaft.addLine(to: tip)
        var point = Path()
        point.move(to: CGPoint(x: tip.x - dx * head - dy * head * 0.8, y: tip.y - dy * head + dx * head * 0.8))
        point.addLine(to: tip)
        point.addLine(to: CGPoint(x: tip.x - dx * head + dy * head * 0.8, y: tip.y - dy * head - dx * head * 0.8))
        return (shaft, point)
    }

    static func pull(_ context: GraphicsContext, _ arrows: (shaft: Path, head: Path), isUnsure: Bool, scale: Double) {
        let color = isUnsure ? guess : .white
        let dash: [CGFloat] = isUnsure ? [3.2 * scale, 4.8 * scale] : []
        cased(context, arrows.head, width: 2.2 * scale, color: color)
        context.stroke(
            arrows.shaft, with: .color(dark.opacity(isUnsure ? 0.6 : 0.72)),
            style: StrokeStyle(lineWidth: 4.9 * scale, lineCap: isUnsure ? .butt : .round))
        context.stroke(
            arrows.shaft, with: .color(color), style: StrokeStyle(lineWidth: 2.2 * scale, lineCap: .butt, dash: dash))
    }

    static func question(_ context: GraphicsContext, at point: CGPoint, scale: Double) {
        let radius = 7.5 * scale
        let circle = Path(ellipseIn: CGRect(x: point.x - radius, y: point.y - radius, width: radius * 2, height: radius * 2))
        context.fill(circle, with: .color(dark.opacity(0.78)))
        context.stroke(circle, with: .color(guess), lineWidth: 1.2 * scale)
        context.draw(Text("?").font(.system(size: radius * 1.45, weight: .bold)).foregroundStyle(guess), at: point)
    }
}
