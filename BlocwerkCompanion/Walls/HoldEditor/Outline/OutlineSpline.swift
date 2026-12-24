import Foundation

/// The smooth hold outline: a closed centripetal Catmull-Rom curve through a few control points. The app draws it
/// while a handle is dragged and the server draws it again on save, so the numbers have to be the server's bit for
/// bit (same operations in the same order, 5 decimals, half to even), or the outline would jump.
enum OutlineSpline {
    /// A detected outline is reduced to at most this many control points when smoothing is turned on.
    static let maxControlPoints = 16
    /// More control points than this are not offered: the curve would stop getting smoother.
    static let maxEditableControlPoints = 32
    /// The curve has at most this many points for up to `maxEditableControlPoints` control points.
    static let maxOutlinePoints = 96

    private static let minSamples = 3
    private static let maxSamples = 12
    private static let tolerance = 5e-5
    private static let minSpacing = 1e-9

    /// The curve through `control`. Fewer than three distinct points come back as they are.
    static func densify(_ control: [DocumentPoint]) -> [DocumentPoint] {
        let points = distinct(control)
        let count = points.count
        guard count >= 3 else {
            return control
        }
        let samples = min(maxSamples, max(minSamples, maxOutlinePoints / count))
        var outline: [DocumentPoint] = []
        outline.reserveCapacity(count * samples)
        for i in 0..<count {
            let around = (
                points[(i + count - 1) % count], points[i], points[(i + 1) % count], points[(i + 2) % count])
            for s in 0..<samples {
                let point = s == 0 ? around.1 : segment(around, at: Double(s) / Double(samples))
                outline.append(DocumentPoint(dx: round5(point.dx), dy: round5(point.dy)))
            }
        }
        return outline
    }

    /// The outline itself when it is small enough, else its simplification to at most `maxControlPoints`.
    static func controlPoints(for outline: [DocumentPoint]) -> [DocumentPoint] {
        let points = distinct(outline)
        guard points.count > maxControlPoints else {
            return points
        }
        let xs = points.map(\.dx)
        let ys = points.map(\.dy)
        let size = max((xs.max() ?? 0) - (xs.min() ?? 0), (ys.max() ?? 0) - (ys.min() ?? 0))
        // Start at 1% of the outline's size, so only real corners are kept.
        return OutlineSimplify.simplify(points, epsilon: size * 0.01, most: maxControlPoints)
    }

    /// Whether `outline` still is the curve of `control`. Whatever rewrote the outline without knowing about control
    /// points leaves them behind, and they must then not be used to redraw it.
    static func isCurve(_ outline: [DocumentPoint], of control: [DocumentPoint]) -> Bool {
        guard control.count >= 3 else {
            return false
        }
        let expected = densify(control)
        return expected.count == outline.count
            && zip(expected, outline).allSatisfy { a, b in
                abs(a.dx - b.dx) <= tolerance && abs(a.dy - b.dy) <= tolerance
            }
    }

    /// How far apart two points are, in the offsets as they are.
    static func distance(_ a: DocumentPoint, _ b: DocumentPoint) -> Double {
        (((a.dx - b.dx) * (a.dx - b.dx)) + ((a.dy - b.dy) * (a.dy - b.dy))).squareRoot()
    }

    private static func round5(_ value: Double) -> Double {
        (value * 1e5).rounded(.toNearestOrEven) / 1e5
    }

    /// Without points that repeat the one before, the last and the first included.
    private static func distinct(_ points: [DocumentPoint]) -> [DocumentPoint] {
        var kept: [DocumentPoint] = []
        for point in points {
            if let last = kept.last, distance(last, point) <= minSpacing {
                continue
            }
            kept.append(point)
        }
        if kept.count > 1, distance(kept[0], kept[kept.count - 1]) <= minSpacing {
            kept.removeLast()
        }
        return kept
    }

    /// The point at `u` (0..1) between p1 and p2, by the Barry-Goldman pyramid with centripetal knots.
    private static func segment(
        _ around: (DocumentPoint, DocumentPoint, DocumentPoint, DocumentPoint),
        at u: Double
    ) -> DocumentPoint {
        let (p0, p1, p2, p3) = around
        let t1 = distance(p0, p1).squareRoot()
        let t2 = t1 + distance(p1, p2).squareRoot()
        let t3 = t2 + distance(p2, p3).squareRoot()
        let t = t1 + ((t2 - t1) * u)
        let a1 = blend(p0, p1, 0, t1, t)
        let a2 = blend(p1, p2, t1, t2, t)
        let a3 = blend(p2, p3, t2, t3, t)
        let b1 = blend(a1, a2, 0, t2, t)
        let b2 = blend(a2, a3, t1, t3, t)
        return blend(b1, b2, t1, t2, t)
    }

    private static func blend(
        _ a: DocumentPoint,
        _ b: DocumentPoint,
        _ ta: Double,
        _ tb: Double,
        _ t: Double
    ) -> DocumentPoint {
        let w = (t - ta) / (tb - ta)
        return DocumentPoint(dx: a.dx + ((b.dx - a.dx) * w), dy: a.dy + ((b.dy - a.dy) * w))
    }
}
