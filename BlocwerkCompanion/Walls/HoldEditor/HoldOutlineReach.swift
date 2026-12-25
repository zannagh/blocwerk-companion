import CoreGraphics

/// How far a hold's drawn outline is from its centre in one direction, as the web's `HoldOutlineReach`: where a mark that
/// sits on the outline goes. In whatever units the offsets and the half sides are given.
enum HoldOutlineReach {
    /// Along the direction (`ux`, `uy`) of length 1. `shape` holds the outline's offsets from the centre; `half` the half
    /// sides of the ellipse, or a foot's square, drawn without one.
    static func along(_ shape: [CGPoint]?, half: CGSize, isFoot: Bool, ux: Double, uy: Double) -> Double {
        let round = 1 / hypot(ux / half.width, uy / half.height)
        if let shape, shape.count >= 3 {
            return polygon(shape, ux: ux, uy: uy) ?? round
        }
        return isFoot ? min(half.width / abs(ux), half.height / abs(uy)) : round
    }

    /// The farthest crossing of the ray with the edges: the outer edge, also where an outline is crossed more than once.
    private static func polygon(_ shape: [CGPoint], ux: Double, uy: Double) -> Double? {
        var best: Double?
        var a = shape[shape.count - 1]
        for b in shape {
            let ex = b.x - a.x, ey = b.y - a.y
            let denominator = ux * ey - uy * ex
            if abs(denominator) >= 1e-12 {
                // Centre + t·u = a + s·e: t along the ray, s along the edge.
                let t = (a.x * ey - a.y * ex) / denominator
                let s = (a.x * uy - a.y * ux) / denominator
                if t > 0, s >= -1e-9, s <= 1 + 1e-9, t > best ?? 0 {
                    best = t
                }
            }
            a = b
        }
        return best
    }
}
