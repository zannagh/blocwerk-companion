import CoreGraphics

/// The part of the photo a hold covers, in the photo's normalised space: its outline, a square for a foot without
/// one, else a circle.
extension HoldsDocumentHold {
    /// The outline's corners, when it has an outline.
    private var corners: [CGPoint]? {
        guard let shape, shape.count >= 3 else {
            return nil
        }
        return shape.map { CGPoint(x: x + $0.dx, y: y + $0.dy) }
    }

    var box: CGRect {
        guard let corners else {
            return CGRect(x: x - radius, y: y - radius, width: 2 * radius, height: 2 * radius)
        }
        let xs = corners.map(\.x), ys = corners.map(\.y)
        let left = xs.min() ?? x, top = ys.min() ?? y
        return CGRect(x: left, y: top, width: (xs.max() ?? x) - left, height: (ys.max() ?? y) - top)
    }

    /// Whether the hold covers a point; a hole in the outline counts as covered, as on the web.
    func covers(_ point: CGPoint) -> Bool {
        guard let corners else {
            let dx = point.x - x, dy = point.y - y
            return isFoot ? abs(dx) <= radius && abs(dy) <= radius : dx * dx + dy * dy <= radius * radius
        }
        var inside = false
        var previous = corners[corners.count - 1]
        for corner in corners {
            if (corner.y > point.y) != (previous.y > point.y),
               point.x < (previous.x - corner.x) * (point.y - corner.y) / (previous.y - corner.y) + corner.x {
                inside.toggle()
            }
            previous = corner
        }
        return inside
    }

    /// The distance on the screen from a point to the hold's edge (its outline's nearest corner).
    func distance(to point: CGPoint, size: CGSize) -> CGFloat {
        guard let corners else {
            return hypot((point.x - x) * size.width, (point.y - y) * size.height) - radius * min(size.width, size.height)
        }
        return corners.map { hypot((point.x - $0.x) * size.width, (point.y - $0.y) * size.height) }.min() ?? .infinity
    }
}
