import CoreGraphics

/// Where a hold's pull arrow and squeeze axis are drawn on a photo shown at `size`, as the web's `HoldPullGeometry`:
/// the shaft's ends are worked out in the photo's fractions and then scaled by the photo's own width and height, so
/// the arrow lies on the stored vector's line on a photo of any aspect, just outside the hold's (elliptic) outline.
/// The head is built in points, so it is not skewed on a wide photo.
enum HoldArrowGeometry {
    private static let minLength = 0.03

    /// The pull arrow from just outside the hold along `pull`; nil when it has no direction.
    static func pull(x: Double, y: Double, radius: Double, pull: DocumentPoint, size: CGSize) -> HoldArrow? {
        guard let (ux, uy) = unit(pull) else {
            return nil
        }
        let shaft = max(radius * 1.6, minLength)
        let sx = x + ux * radius * 1.05
        let sy = y + uy * radius * 1.05
        return between(sx, sy, sx + ux * shaft, sy + uy * shaft, size: size)
    }

    /// The two arrows of a squeeze axis (→•←), one on each side of the hold pointing in at it; nil without an axis.
    static func squeeze(
        x: Double, y: Double, radius: Double, axis: DocumentPoint, size: CGSize
    ) -> (first: HoldArrow, second: HoldArrow)? {
        guard let (ux, uy) = unit(axis) else {
            return nil
        }
        let near = radius * 1.05
        let far = near + max(radius * 1.1, minLength * 0.7)
        guard let first = between(x - ux * far, y - uy * far, x - ux * near, y - uy * near, size: size),
              let second = between(x + ux * far, y + uy * far, x + ux * near, y + uy * near, size: size)
        else {
            return nil
        }
        return (first, second)
    }

    static func pull(of hold: HoldsDocumentHold, size: CGSize) -> HoldArrow? {
        hold.pull.flatMap { pull(x: hold.x, y: hold.y, radius: hold.radius, pull: $0, size: size) }
    }

    static func squeeze(of hold: HoldsDocumentHold, size: CGSize) -> (first: HoldArrow, second: HoldArrow)? {
        hold.squeeze.flatMap { squeeze(x: hold.x, y: hold.y, radius: hold.radius, axis: $0, size: size) }
    }

    private static func unit(_ vector: DocumentPoint) -> (Double, Double)? {
        let length = (vector.dx * vector.dx + vector.dy * vector.dy).squareRoot()
        guard length > 1e-6, length.isFinite else {
            return nil
        }
        return (vector.dx / length, vector.dy / length)
    }

    /// An arrow from (sx, sy) to its tip at (ex, ey), given in photo fractions, in points on a photo of `size`.
    private static func between(_ sx: Double, _ sy: Double, _ ex: Double, _ ey: Double, size: CGSize) -> HoldArrow? {
        let start = CGPoint(x: sx * size.width, y: sy * size.height)
        let tip = CGPoint(x: ex * size.width, y: ey * size.height)
        let shaft = hypot(tip.x - start.x, tip.y - start.y)
        guard shaft > 0 else {
            return nil
        }
        let ux = (tip.x - start.x) / shaft
        let uy = (tip.y - start.y) / shaft
        let head = shaft * 0.38
        let base = CGPoint(x: tip.x - ux * head, y: tip.y - uy * head)
        let px = -uy * head * 0.7
        let py = ux * head * 0.7
        return HoldArrow(
            start: start, tip: tip, left: CGPoint(x: base.x + px, y: base.y + py),
            right: CGPoint(x: base.x - px, y: base.y - py))
    }
}
