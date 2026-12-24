import CoreGraphics

/// Plain geometry of closed outlines on the screen, as the web editor's `shape-geometry.js`.
enum OutlineGeometry {
    static func distance(_ a: CGPoint, _ b: CGPoint) -> CGFloat {
        hypot(a.x - b.x, a.y - b.y)
    }

    static func distance(_ p: CGPoint, toSegment a: CGPoint, _ b: CGPoint) -> CGFloat {
        let vx = b.x - a.x, vy = b.y - a.y
        let length = vx * vx + vy * vy
        let t = length > 0 ? min(max(((p.x - a.x) * vx + (p.y - a.y) * vy) / length, 0), 1) : 0
        return hypot(p.x - (a.x + t * vx), p.y - (a.y + t * vy))
    }

    /// True when no two edges that are not neighbours touch or cross.
    static func isSimple(_ outline: [CGPoint]) -> Bool {
        OutlineCheck.isSimple(outline.map { DocumentPoint(dx: $0.x, dy: $0.y) })
    }

    /// Positive or negative by the way round.
    static func signedArea(_ outline: [CGPoint]) -> CGFloat {
        var sum: CGFloat = 0
        var a = outline[outline.count - 1]
        for b in outline {
            sum += a.x * b.y - a.y * b.x
            a = b
        }
        return sum / 2
    }
}
