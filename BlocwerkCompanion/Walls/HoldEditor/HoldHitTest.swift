import CoreGraphics

/// Which hold a finger means.
enum HoldHitTest {
    /// How far from a hold a tap still means it, in screen points.
    static let reach: CGFloat = 20

    /// The smallest hold under the spot, else the nearest one within reach.
    static func hold(at point: CGPoint, in holds: [EditedHold], viewport: StageViewport) -> EditedHold? {
        let spot = CGPoint(x: point.x - viewport.origin.x, y: point.y - viewport.origin.y)
        var under: (hold: EditedHold, area: CGFloat)?
        var near: (hold: EditedHold, distance: CGFloat)?
        for hold in holds {
            let path = HoldOutline.path(hold, in: viewport.size)
            let box = path.boundingRect
            let distance = hypot(max(box.minX - spot.x, 0, spot.x - box.maxX), max(box.minY - spot.y, 0, spot.y - box.maxY))
            guard distance <= reach else {
                continue
            }
            if path.contains(spot) {
                if box.width * box.height < under?.area ?? .infinity {
                    under = (hold, box.width * box.height)
                }
            } else if distance < near?.distance ?? .infinity {
                near = (hold, distance)
            }
        }
        return under?.hold ?? near?.hold
    }
}
