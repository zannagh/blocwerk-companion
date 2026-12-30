import SwiftUI

/// How the live view's lines look. Every line has a dark edge, so it reads on pale and on dark holds alike.
enum RecognitionInk {
    /// A colour that can be mixed on the way from one to another.
    struct Tone: Sendable {
        let red: Double
        let green: Double
        let blue: Double

        init(_ red: Double, _ green: Double, _ blue: Double) {
            (self.red, self.green, self.blue) = (red / 255, green / 255, blue / 255)
        }

        var color: Color { Color(red: red, green: green, blue: blue) }

        func towards(_ other: Tone, _ share: Double) -> Color {
            Color(
                red: red + (other.red - red) * share, green: green + (other.green - green) * share,
                blue: blue + (other.blue - blue) * share)
        }
    }

    static let white = Tone(255, 255, 255)
    static let lead = Tone(255, 74, 104)
    static let dark = Tone(12, 12, 24).color
    static let guess = Tone(255, 232, 184).color
    static let question = Tone(255, 226, 166).color

    /// The holds' colours as the website draws them here: bright enough to read as a line on a photo.
    private static let lines: [String: Tone] = [
        "yellow": Tone(255, 214, 64), "red": Tone(255, 104, 104), "pink": Tone(255, 146, 192), "salmon": Tone(255, 160, 136),
        "orange": Tone(255, 166, 84), "blue": Tone(98, 176, 255), "green": Tone(92, 224, 138), "purple": Tone(204, 150, 255),
        "white": white, "gray": Tone(190, 197, 205), "black": Tone(214, 218, 228), "wood-light": Tone(232, 190, 142),
        "wood-medium": Tone(214, 160, 104), "wood-dark": Tone(196, 140, 96),
    ]

    /// One whose colour is not clear stays white, like its box.
    static func line(_ key: String?) -> Tone {
        key.flatMap { lines[$0.lowercased()] } ?? white
    }

    static func cased(
        _ context: GraphicsContext, _ path: Path, width: Double, color: Color, edge: Double = 0.66, scale: Double
    ) {
        let style = { (width: Double) in StrokeStyle(lineWidth: width * scale, lineCap: .round, lineJoin: .round) }
        context.stroke(path, with: .color(dark.opacity(edge)), style: style(width + 2.6))
        context.stroke(path, with: .color(color), style: style(width))
    }

    /// Adds the four corners of a box, as brackets.
    static func addCorners(_ box: CGRect, length: Double, to path: inout Path) {
        let way = min(length, box.width * 0.36, box.height * 0.36)
        for (x, dx) in [(box.minX, way), (box.maxX, -way)] {
            for (y, dy) in [(box.minY, way), (box.maxY, -way)] {
                path.move(to: CGPoint(x: x + dx, y: y))
                path.addLine(to: CGPoint(x: x, y: y))
                path.addLine(to: CGPoint(x: x, y: y + dy))
            }
        }
    }

    static func corners(_ box: CGRect, length: Double) -> Path {
        var path = Path()
        addCorners(box, length: length, to: &path)
        return path
    }

    static func add(
        _ arrow: RecognitionArrow, to arrows: inout RecognitionPicture.Arrows, measures: RecognitionArrow.Measures
    ) {
        let ends = arrow.headEnds(measures)
        arrows.shaft.move(to: arrow.start)
        arrows.shaft.addLine(to: arrow.tip)
        arrows.head.move(to: ends.0)
        arrows.head.addLine(to: arrow.tip)
        arrows.head.addLine(to: ends.1)
    }

    /// A guessed arrow's shaft is dashed, each dash with its own dark edge.
    static func pull(_ context: GraphicsContext, _ arrows: RecognitionPicture.Arrows, isUnsure: Bool, scale: Double) {
        guard !arrows.shaft.isEmpty else {
            return
        }
        let style = { (width: Double, dash: [CGFloat], phase: Double) in
            StrokeStyle(
                lineWidth: width * scale, lineCap: isUnsure ? .butt : .round, lineJoin: .round,
                dash: isUnsure ? dash.map { $0 * scale } : [], dashPhase: isUnsure ? phase * scale : 0)
        }
        for (color, width, dash, phase) in [
            (dark.opacity(isUnsure ? 0.6 : 0.72), 4.9, [CGFloat(5.6), 2.4], 0.0),
            (isUnsure ? guess : white.color, 2.2, [3.2, 4.8], -1.2),
        ] {
            context.stroke(arrows.shaft, with: .color(color), style: style(width, dash, phase))
            context.stroke(
                arrows.head, with: .color(color), style: StrokeStyle(lineWidth: width * scale, lineCap: .round, lineJoin: .round))
        }
    }

    static func question(_ context: GraphicsContext, at point: CGPoint, scale: Double, share: Double = 1) {
        let radius = 7.5 * scale * share
        let circle = Path(ellipseIn: CGRect(x: point.x - radius, y: point.y - radius, width: radius * 2, height: radius * 2))
        context.fill(circle, with: .color(dark.opacity(0.78)))
        context.stroke(circle, with: .color(question), lineWidth: 1.2 * scale)
        context.draw(Text("?").font(.system(size: radius * 1.45, weight: .bold)).foregroundStyle(question), at: point)
    }
}
