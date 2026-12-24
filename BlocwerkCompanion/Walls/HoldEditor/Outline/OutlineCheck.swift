import Foundation

/// The server's check on an edited outline, run before saving so the editor can say what is wrong while the hand
/// is still there. The sentences are the server's.
enum OutlineCheck {
    /// The most outline points an edit may send.
    static let maxPoints = 400

    /// How far (in the photo's 0..1 space) an outline may reach past the photo's edge.
    private static let edgeSlack = 0.01

    /// Why the outline around the centre (`x`, `y`) cannot be stored, or nil when it can. With `isControl`,
    /// `points` are the control points of a smooth outline and their curve is what counts.
    static func problem(x: Double, y: Double, points: [DocumentPoint], isControl: Bool) -> String? {
        guard points.count >= 3 else {
            return "An outline needs at least three points."
        }
        let most = isControl ? OutlineSpline.maxEditableControlPoints : maxPoints
        guard points.count <= most else {
            return "An outline can have at most \(most) points."
        }
        guard points.allSatisfy({ $0.dx.isFinite && $0.dy.isFinite }) else {
            return "The outline has an invalid point."
        }
        let outline = isControl ? OutlineSpline.densify(points) : points
        let placed = outline.map { DocumentPoint(dx: x + $0.dx, dy: y + $0.dy) }
        let range = -edgeSlack...(1 + edgeSlack)
        guard placed.allSatisfy({ range.contains($0.dx) && range.contains($0.dy) }) else {
            return "The outline must stay on the photo."
        }
        guard area(placed) >= 1e-9 else {
            return "The outline has no area left."
        }
        guard isSimple(placed) else {
            return "The outline would cross itself."
        }
        return nil
    }

    /// The area inside the ring, whichever way round it runs.
    static func area(_ ring: [DocumentPoint]) -> Double {
        guard var previous = ring.last else {
            return 0
        }
        var sum = 0.0
        for point in ring {
            sum += (previous.dx * point.dy) - (previous.dy * point.dx)
            previous = point
        }
        return abs(sum / 2)
    }

    /// True when no two edges that are not neighbours cross or touch.
    static func isSimple(_ ring: [DocumentPoint]) -> Bool {
        let count = ring.count
        for i in 0..<count {
            for j in stride(from: i + 2, to: count, by: 1) where !(i == 0 && j == count - 1) {
                if intersect(ring[i], ring[(i + 1) % count], ring[j], ring[(j + 1) % count]) {
                    return false
                }
            }
        }
        return true
    }

    /// True when the closed segments `a`–`b` and `c`–`d` share a point.
    private static func intersect(
        _ a: DocumentPoint,
        _ b: DocumentPoint,
        _ c: DocumentPoint,
        _ d: DocumentPoint
    ) -> Bool {
        let d1 = turn(a, b, c)
        let d2 = turn(a, b, d)
        let d3 = turn(c, d, a)
        let d4 = turn(c, d, b)
        let cross = ((d1 > 0 && d2 < 0) || (d1 < 0 && d2 > 0)) && ((d3 > 0 && d4 < 0) || (d3 < 0 && d4 > 0))
        return cross
            || (d1 == 0 && within(a, b, c))
            || (d2 == 0 && within(a, b, d))
            || (d3 == 0 && within(c, d, a))
            || (d4 == 0 && within(c, d, b))
    }

    /// Which side of the line `from`–`to` the point lies on, by the sign.
    private static func turn(_ from: DocumentPoint, _ to: DocumentPoint, _ point: DocumentPoint) -> Double {
        ((to.dx - from.dx) * (point.dy - from.dy)) - ((to.dy - from.dy) * (point.dx - from.dx))
    }

    /// Whether `p`, known to be on the line, lies between `a` and `b`.
    private static func within(_ a: DocumentPoint, _ b: DocumentPoint, _ p: DocumentPoint) -> Bool {
        min(a.dx, b.dx) <= p.dx && p.dx <= max(a.dx, b.dx) && min(a.dy, b.dy) <= p.dy && p.dy <= max(a.dy, b.dy)
    }
}
