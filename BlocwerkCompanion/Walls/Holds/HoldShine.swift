import SwiftUI

/// A boulder's hold as the web app outlines it (`hold-shine`): a soft glow, a dark casing, the role colour and a
/// thin light line, on the smoothed outline, with no fill. A virtual or kept hold gets the plain dashed look.
enum HoldShine {
    static func draw(
        _ hold: HoldsDocumentHold, colour hex: UInt32, in context: inout GraphicsContext, size: CGSize
    ) {
        stroke(HoldOutline.path(for: hold, in: size, smooth: true), colour: hex, plain: hold.isVirtual || hold.kept, in: &context)
    }

    /// The same strokes along any outline (the 3D magnifier's projected ones); `plain` for a virtual or kept hold.
    static func stroke(_ path: Path, colour hex: UInt32, plain: Bool, in context: inout GraphicsContext) {
        let colour = HoldPalette.rgb(hex)
        if plain {
            context.stroke(path, with: .color(.black.opacity(0.5)), style: line(4))
            context.stroke(
                path, with: .color(lightened(hex).opacity(0.85)), style: line(2, dash: [7, 5]))
            return
        }
        context.drawLayer { glow in
            glow.addFilter(.blur(radius: 2))
            glow.stroke(path, with: .color(colour.opacity(0.38)), style: line(11))
        }
        context.stroke(path, with: .color(.black.opacity(0.6)), style: line(5.5))
        context.stroke(path, with: .color(colour), style: line(3.5))
        context.stroke(path, with: .color(.white.opacity(0.75)), style: line(1))
    }

    /// A hold on or over the tapped one: darker and without the shine; the light casing keeps it readable on a dark panel.
    static func strokeDark(_ path: Path, colour hex: UInt32, in context: inout GraphicsContext) {
        func mix(_ shift: UInt32) -> Double {
            0.42 * Double((hex >> shift) & 0xFF) / 255
        }
        context.stroke(path, with: .color(.white.opacity(0.45)), style: line(4.5))
        context.stroke(path, with: .color(Color(red: mix(16), green: mix(8), blue: mix(0))), style: line(2.5))
    }

    private static func line(_ width: CGFloat, dash: [CGFloat] = []) -> StrokeStyle {
        StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round, dash: dash)
    }

    /// The colour mixed 65 % with white, as the web's `color-mix` does for the plain look.
    private static func lightened(_ hex: UInt32) -> Color {
        func mix(_ shift: UInt32) -> Double {
            0.65 * Double((hex >> shift) & 0xFF) / 255 + 0.35
        }
        return Color(red: mix(16), green: mix(8), blue: mix(0))
    }
}
