import CoreGraphics

/// Shapes on a floor or on the screen, as the website's `gym-map-shapes.js`.
enum GymMapGeometry {
    static func box(_ points: [CGPoint]) -> CGRect {
        let (x, y) = (points.map(\.x), points.map(\.y))
        let (left, top) = (x.min() ?? 0, y.min() ?? 0)
        return CGRect(x: left, y: top, width: (x.max() ?? 0) - left, height: (y.max() ?? 0) - top)
    }

    static func edges(_ points: [CGPoint], closed: Bool) -> [(CGPoint, CGPoint)] {
        let count = closed ? points.count : max(0, points.count - 1)
        return (0..<count).map { (points[$0], points[($0 + 1) % points.count]) }
    }

    /// The part of a closed shape inside `rect`.
    static func cut(_ points: [CGPoint], to rect: CGRect) -> [CGPoint] {
        let sides: [(CGPoint) -> CGFloat] = [
            { $0.x - rect.minX }, { $0.y - rect.minY }, { rect.maxX - $0.x }, { rect.maxY - $0.y },
        ]
        return sides.reduce(points) { ring, within in
            ring.indices.flatMap { index -> [CGPoint] in
                let (p, q) = (ring[index], ring[(index + 1) % ring.count])
                let (a, b) = (within(p), within(q))
                let kept = a >= 0 ? [p] : []
                guard a * b < 0 else {
                    return kept
                }
                let t = a / (a - b)
                return kept + [CGPoint(x: p.x + (q.x - p.x) * t, y: p.y + (q.y - p.y) * t)]
            }
        }
    }

    static func contains(_ points: [CGPoint], _ p: CGPoint) -> Bool {
        var within = false
        for (a, b) in edges(points, closed: true) where (b.y > p.y) != (a.y > p.y) {
            if p.x < (a.x - b.x) * (p.y - b.y) / (a.y - b.y) + b.x {
                within.toggle()
            }
        }
        return within
    }

    /// Whether a box and a shape have anything in common, a thin band across the box too.
    static func meets(_ points: [CGPoint], _ rect: CGRect) -> Bool {
        let middle = CGPoint(x: rect.midX, y: rect.midY)
        return contains(points, middle) || box(cut(points, to: rect)).size != .zero
    }

    /// How far `p` is from the line `a` to `b`.
    static func distance(_ p: CGPoint, _ a: CGPoint, _ b: CGPoint) -> CGFloat {
        let (dx, dy) = (b.x - a.x, b.y - a.y)
        let length = dx * dx + dy * dy
        let t = length == 0 ? 0 : max(0, min(1, ((p.x - a.x) * dx + (p.y - a.y) * dy) / length))
        return hypot(p.x - a.x - dx * t, p.y - a.y - dy * t)
    }

    /// The room around `p` inside the shape, -1 outside it.
    static func room(_ points: [CGPoint], _ p: CGPoint) -> CGFloat {
        contains(points, p) ? edges(points, closed: true).map { distance(p, $0.0, $0.1) }.min() ?? -1 : -1
    }

    /// The spot with the most room around it, rather near the middle: where a word is tried first.
    static func heart(_ points: [CGPoint]) -> CGPoint {
        let box = box(points)
        var best = CGPoint(x: box.midX, y: box.midY)
        var most: CGFloat = -1
        for i in 1..<24 {
            for j in 1..<24 {
                let p = CGPoint(x: box.minX + box.width * CGFloat(i) / 24, y: box.minY + box.height * CGFloat(j) / 24)
                let worth = room(points, p) - hypot(p.x - box.midX, p.y - box.midY) * 0.06
                if worth > most {
                    (best, most) = (p, worth)
                }
            }
        }
        return best
    }
}
