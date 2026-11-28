import SwiftUI

/// The hold overlay of one panel photo, read-only, drawn at the photo's laid-out size so it stays sharp when zoomed.
/// On the wall view (`roles` nil) holds are tinted by their paint, kept ones hidden; on a boulder (`roles` set)
/// only the boulder's holds are passed in and each is outlined in its role's colour.
struct HoldOverlay: View {
    let holds: [HoldsDocumentHold]
    var roles: [UUID: HoldRole]?
    var drawsEveryHold = true

    var body: some View {
        Canvas { context, size in
            for hold in holds {
                if let roles {
                    HoldShine.draw(
                        hold, colour: BoulderHoldColors.outline(roles[hold.id] ?? Self.plainRole),
                        in: &context, size: size)
                } else if drawsEveryHold && !hold.kept {
                    Self.drawContext(hold, in: &context, size: size)
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private static let plainRole = HoldRole(kind: .normal, usage: .handAndFoot)

    /// A wall hold: its paint, faintly filled and outlined; a virtual one dashed.
    private static func drawContext(_ hold: HoldsDocumentHold, in context: inout GraphicsContext, size: CGSize) {
        // One unit of the web overlay's 100 x 100 view box.
        let unit = (size.width + size.height) / 200
        let path = HoldOutline.path(for: hold, in: size)
        context.fill(path, with: .color(HoldPalette.fill(hold.color, alpha: 0.35)), style: FillStyle(eoFill: true))
        let dash = hold.isVirtual ? [0.6 * unit, 0.4 * unit] : []
        context.stroke(
            path, with: .color(HoldPalette.stroke(hold.color)),
            style: StrokeStyle(lineWidth: 0.25 * unit, dash: dash))
    }
}
