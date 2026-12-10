import SwiftUI

/// Draws a hold's pull arrow (white) and squeeze axis (amber, so it never reads as the pull), each on a dark casing,
/// as the web's `hold-pull` and `hold-squeeze`. Line widths are in points, so they keep their weight when zoomed.
enum HoldArrowStroke {
    /// The web's `#ffb020`.
    static let squeezeColour = Color(red: 1, green: 0xB0 / 255, blue: 0x20 / 255)

    static func draw(_ hold: HoldsDocumentHold, in context: inout GraphicsContext, size: CGSize) {
        if let pair = HoldArrowGeometry.squeeze(of: hold, size: size) {
            stroke([pair.first, pair.second], colour: squeezeColour, in: &context)
        }
        if let arrow = HoldArrowGeometry.pull(of: hold, size: size) {
            stroke([arrow], colour: .white, in: &context)
        }
    }

    private static func stroke(_ arrows: [HoldArrow], colour: Color, in context: inout GraphicsContext) {
        var path = Path()
        for arrow in arrows {
            path.move(to: arrow.start)
            path.addLine(to: arrow.tip)
            path.move(to: arrow.left)
            path.addLine(to: arrow.tip)
            path.addLine(to: arrow.right)
        }
        context.stroke(path, with: .color(.black.opacity(0.65)), style: line(5))
        context.stroke(path, with: .color(colour), style: line(2.5))
    }

    private static func line(_ width: CGFloat) -> StrokeStyle {
        StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round)
    }
}
