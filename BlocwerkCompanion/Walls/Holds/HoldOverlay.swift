import SwiftUI

/// The hold overlay of one panel photo, read-only, drawn at the photo's laid-out size so it stays sharp when zoomed.
/// On the wall view (`roles` nil) holds are tinted by their paint; kept ones (the last update did not find them) are
/// hidden unless `showsKept`, then drawn faded and dashed as on the web. On a boulder (`roles` set) only the
/// boulder's holds are passed in and each is outlined in its role's colour, with its pull arrow and squeeze axis
/// when the web set them.
struct HoldOverlay: View {
    let holds: [HoldsDocumentHold]
    var roles: [UUID: HoldRole]?
    var drawsEveryHold = true
    var showsKept = false
    /// Off while something else colours the holds: a wall hold's paint over it would change what it says.
    var fills = true

    var body: some View {
        Canvas { context, size in
            for hold in holds {
                if let roles {
                    HoldShine.draw(
                        hold, colour: BoulderHoldColors.outline(roles[hold.id] ?? Self.plainRole),
                        in: &context, size: size)
                    HoldArrowStroke.draw(hold, in: &context, size: size)
                } else if Self.draws(hold, every: drawsEveryHold, kept: showsKept) {
                    Self.drawContext(hold, fills: fills, in: &context, size: size)
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private static let plainRole = HoldRole(kind: .normal, usage: .handAndFoot)

    /// Whether the wall view draws a hold: a kept one only when they are asked for (also with "Show all holds"
    /// off, as on the web), the others with "Show all holds".
    nonisolated static func draws(_ hold: HoldsDocumentHold, every: Bool, kept: Bool) -> Bool {
        hold.kept ? kept : every
    }

    /// A wall hold: its paint, faintly filled and outlined; a virtual one dashed; a kept one fainter and dashed.
    private static func drawContext(_ hold: HoldsDocumentHold, fills: Bool, in context: inout GraphicsContext, size: CGSize) {
        // One unit of the web overlay's 100 x 100 view box.
        let unit = (size.width + size.height) / 200
        let path = HoldOutline.path(for: hold, in: size)
        if fills {
            let fill = hold.kept ? 0.35 * 0.2 : 0.35
            context.fill(path, with: .color(HoldPalette.fill(hold.color, alpha: fill)), style: FillStyle(eoFill: true))
        }
        let dash = hold.kept ? [0.9 * unit, 0.7 * unit] : hold.isVirtual ? [0.6 * unit, 0.4 * unit] : []
        context.stroke(
            path, with: .color(HoldPalette.stroke(hold.color).opacity(hold.kept ? 0.55 : 1)),
            style: StrokeStyle(lineWidth: 0.25 * unit, dash: dash))
    }
}
