import Foundation

/// Fewer points for the same shape: Douglas-Peucker on a closed ring, as the server does it, so that turning
/// smoothing on picks the same control points here and there.
enum OutlineSimplify {
    /// Splits the ring at its first point and the one farthest from it, simplifies both halves with `epsilon`, and
    /// raises `epsilon` until at most `most` points remain. Gives the ring back when that does not work out.
    static func simplify(_ ring: [DocumentPoint], epsilon: Double, most: Int) -> [DocumentPoint] {
        guard ring.count > 3 else {
            return ring
        }
        // The first of equally far points, as on the server.
        var far = 1
        var farthest = OutlineSpline.distance(ring[1], ring[0])
        for i in 2..<ring.count where OutlineSpline.distance(ring[i], ring[0]) > farthest {
            far = i
            farthest = OutlineSpline.distance(ring[i], ring[0])
        }
        let first = Array(ring[...far])
        let second = Array(ring[far...]) + [ring[0]]
        var epsilon = epsilon
        for _ in 0..<24 {
            let kept = reduce(first, epsilon: epsilon) + reduce(second, epsilon: epsilon)
            if kept.count <= most {
                return kept.count >= 3 ? kept : ring
            }
            epsilon *= 1.5
        }
        return ring
    }

    /// The points of an open chain that stay, without its last one: the next chain starts there.
    private static func reduce(_ chain: [DocumentPoint], epsilon: Double) -> [DocumentPoint] {
        var keep = Array(repeating: false, count: chain.count)
        keep[0] = true
        mark(chain, from: 0, to: chain.count - 1, epsilon: epsilon, keep: &keep)
        return chain.indices.dropLast().filter { keep[$0] }.map { chain[$0] }
    }

    private static func mark(
        _ chain: [DocumentPoint],
        from: Int,
        to: Int,
        epsilon: Double,
        keep: inout [Bool]
    ) {
        var most = 0.0
        var index: Int?
        for i in stride(from: from + 1, to: to, by: 1) {
            let off = OutlineSpline.distance(closest(to: chain[i], from: chain[from], to: chain[to]), chain[i])
            if off > most {
                most = off
                index = i
            }
        }
        guard let index, most > epsilon else {
            return
        }
        keep[index] = true
        mark(chain, from: from, to: index, epsilon: epsilon, keep: &keep)
        mark(chain, from: index, to: to, epsilon: epsilon, keep: &keep)
    }

    /// The point of the segment `a`–`b` closest to `p`.
    private static func closest(to p: DocumentPoint, from a: DocumentPoint, to b: DocumentPoint) -> DocumentPoint {
        let abx = b.dx - a.dx
        let aby = b.dy - a.dy
        let length2 = (abx * abx) + (aby * aby)
        guard length2 >= 1e-18 else {
            return a
        }
        let t = min(1, max(0, (((p.dx - a.dx) * abx) + ((p.dy - a.dy) * aby)) / length2))
        return DocumentPoint(dx: a.dx + (abx * t), dy: a.dy + (aby * t))
    }
}
