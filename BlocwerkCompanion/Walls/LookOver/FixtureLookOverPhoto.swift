#if DEBUG
import UIKit

/// The debug look-over's panel: a portrait photo drawn here, with a hold drawn where the document says one is, and
/// none where a hold could not be found.
enum FixtureLookOverPhoto {
    static let size = CGSize(width: 900, height: 1200)

    /// Where each missing hold was, by its colour.
    static func spot(of colour: String) -> CGPoint {
        let spots = [
            "purple": CGPoint(x: 0.5, y: 0.5), "orange": CGPoint(x: 0.3, y: 0.7), "black": CGPoint(x: 0.72, y: 0.76),
            "blue": CGPoint(x: 0.24, y: 0.3),
        ]
        return spots[colour] ?? CGPoint(x: 0.5, y: 0.5)
    }

    /// The holds on the photo. The first is beside where the purple one was, up and to the left.
    static let found: [LookOverPanelHold] = [
        ("purple", 0.42, 0.42, 0.03), ("white", 0.62, 0.43, 0.026), ("gray", 0.4, 0.56, 0.022), ("red", 0.47, 0.615, 0.022),
        ("blue", 0.66, 0.58, 0.028), ("orange", 0.22, 0.63, 0.026), ("yellow", 0.2, 0.46, 0.02), ("green", 0.55, 0.3, 0.024),
        ("pink", 0.78, 0.3, 0.03), ("black", 0.33, 0.82, 0.022), ("white", 0.55, 0.75, 0.02), ("red", 0.8, 0.62, 0.02),
        ("gray", 0.34, 0.34, 0.018), ("green", 0.12, 0.76, 0.024),
    ].enumerated().map { index, spec in
        let id = UUID(uuidString: String(format: "f0000000-0000-4000-8000-%012d", index)) ?? UUID()
        return hold(id, spec.0, at: CGPoint(x: spec.1, y: spec.2), radius: spec.3)
    }

    static func hold(_ id: UUID, _ colour: String, at spot: CGPoint, radius: Double = 0.028) -> LookOverPanelHold {
        let reach = radius * size.height
        let corners = [(-1.0, -0.4), (-0.3, -0.9), (0.6, -0.6), (1.0, 0.3), (0.3, 0.8), (-0.6, 0.6)]
        let shape = corners.map { DocumentPoint(dx: $0.0 * reach / size.width, dy: $0.1 * reach / size.height) }
        return LookOverPanelHold(id: id, x: spot.x, y: spot.y, radius: radius, color: colour, shapePoints: shape)
    }

    static func json(_ hold: LookOverPanelHold, kept: Bool) -> [String: Any] {
        [
            "id": hold.id.uuidString, "x": hold.x, "y": hold.y, "radius": hold.radius, "color": hold.color ?? "gray",
            "shapePoints": (hold.shapePoints ?? []).map { ["dx": $0.dx, "dy": $0.dy] }, "isVirtual": false, "kept": kept,
        ]
    }

    /// A wooden wall with screw holes and the found holds.
    static let image: UIImage = {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        return UIGraphicsImageRenderer(size: size, format: format).image { context in
            UIColor(red: 0.83, green: 0.74, blue: 0.6, alpha: 1).setFill()
            context.fill(CGRect(origin: .zero, size: size))
            UIColor(red: 0.6, green: 0.5, blue: 0.38, alpha: 1).setFill()
            for index in 0..<13 * 17 {
                let spot = CGPoint(x: 30 + CGFloat(index % 13) * 70, y: 30 + CGFloat(index / 13) * 70)
                UIBezierPath(ovalIn: CGRect(x: spot.x, y: spot.y, width: 7, height: 7)).fill()
            }
            for hold in found {
                UIColor(HoldPalette.fill(hold.color, alpha: 1)).setFill()
                UIBezierPath(cgPath: hold.path(in: size).cgPath).fill()
                UIColor(white: 0.15, alpha: 0.8).setFill()
                UIBezierPath(ovalIn: CGRect(x: hold.x * size.width - 4, y: hold.y * size.height - 4, width: 8, height: 8)).fill()
            }
        }
    }()
}
#endif
