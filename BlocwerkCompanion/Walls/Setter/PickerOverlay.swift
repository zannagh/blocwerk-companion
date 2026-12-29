import SwiftUI

/// The setter's hold overlay, as the web picker draws it: a picked hold filled and outlined in its role's colour,
/// a hold of the "feet of one colour" rule in orange, a virtual hold dashed purple, every other hold invisible but
/// still a tap target; the tapped hold shines.
struct PickerOverlay: View {
    let holds: [HoldsDocumentHold]
    let picks: [UUID: HoldRole]
    let footColour: String?
    let tapped: UUID?
    /// Picks that are only a guess: outlined in amber dashes until confirmed.
    var guessed: Set<UUID> = []

    var body: some View {
        Canvas { context, size in
            let unit = (size.width + size.height) / 200
            for hold in holds {
                draw(hold, in: &context, size: size, unit: unit)
            }
            if let tapped, let hold = holds.first(where: { $0.id == tapped }) {
                let colour = picks[hold.id].map(BoulderHoldColors.outline) ?? 0xFFFFFF
                HoldShine.draw(hold, colour: colour, in: &context, size: size)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func draw(_ hold: HoldsDocumentHold, in context: inout GraphicsContext, size: CGSize, unit: CGFloat) {
        let path = HoldOutline.path(for: hold, in: size)
        let isGuess = guessed.contains(hold.id)
        let dash: [CGFloat] = hold.isVirtual || isGuess ? [0.6 * unit, 0.4 * unit] : []
        if let role = picks[hold.id] {
            let fill = role.usage == .footOnly ? BoulderHoldColors.foot : BoulderHoldColors.stroke(role.kind)
            let opacity = role.usage == .handOnly ? 0.55 * 0.15 : 0.55
            context.fill(path, with: .color(HoldPalette.rgb(fill, opacity: opacity)), style: FillStyle(eoFill: true))
            let outline = isGuess ? Self.guessColour : BoulderHoldColors.stroke(role.kind)
            context.stroke(path, with: .color(HoldPalette.rgb(outline)), style: StrokeStyle(lineWidth: 0.4 * unit, dash: dash))
        } else if let footColour, hold.color == footColour {
            context.fill(path, with: .color(HoldPalette.rgb(BoulderHoldColors.foot, opacity: 0.45)), style: FillStyle(eoFill: true))
            context.stroke(path, with: .color(HoldPalette.rgb(BoulderHoldColors.foot)), style: StrokeStyle(lineWidth: 0.4 * unit))
        } else if hold.isVirtual {
            context.stroke(path, with: .color(HoldPalette.rgb(0xC86DFF)), style: StrokeStyle(lineWidth: 0.2 * unit, dash: dash))
        }
    }

    /// The web's amber for a guessed pick.
    static let guessColour: UInt32 = 0xF59E0B

    /// The hold under a tap at `point` in a drawn image of `size`: the topmost whose outline contains it (`holds`
    /// lie back to front, see `WallPanelGrid.pickable`), else the nearest centre within 22 points.
    static func hold(at point: CGPoint, in size: CGSize, among holds: [HoldsDocumentHold]) -> HoldsDocumentHold? {
        if let hit = holds.reversed().first(where: { HoldOutline.path(for: $0, in: size).contains(point, eoFill: false) }) {
            return hit
        }
        let nearest = holds.min { distance($0, point, size) < distance($1, point, size) }
        return nearest.flatMap { distance($0, point, size) <= 22 ? $0 : nil }
    }

    private static func distance(_ hold: HoldsDocumentHold, _ point: CGPoint, _ size: CGSize) -> CGFloat {
        hypot(hold.x * size.width - point.x, hold.y * size.height - point.y)
    }
}
