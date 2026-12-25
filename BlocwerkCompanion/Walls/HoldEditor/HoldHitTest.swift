import CoreGraphics

/// Which hold a finger means.
enum HoldHitTest {
    /// How far from a hold a tap still means it, in screen points.
    static let reach: CGFloat = 20

    /// The front one of the holds under the spot (`HoldPile`), else the nearest one within reach.
    static func hold(at point: CGPoint, in holds: [EditedHold], viewport: StageViewport) -> EditedHold? {
        let spot = CGPoint(x: point.x - viewport.origin.x, y: point.y - viewport.origin.y)
        var under: [EditedHold] = []
        var near: (hold: EditedHold, distance: CGFloat)?
        for hold in holds {
            let path = HoldOutline.outer(hold, in: viewport.size)
            let box = path.boundingRect
            let distance = hypot(max(box.minX - spot.x, 0, spot.x - box.maxX), max(box.minY - spot.y, 0, spot.y - box.maxY))
            guard distance <= reach else {
                continue
            }
            if path.contains(spot) {
                under.append(hold)
            } else if distance < near?.distance ?? .infinity {
                near = (hold, distance)
            }
        }
        guard under.count > 1 else {
            return under.first ?? near?.hold
        }
        let ids = Set(under.map(\.id))
        // Of all holds: what lies between two that were hit counts too.
        return HoldPile.backToFront(holds).last { ids.contains($0.id) }
    }
}
