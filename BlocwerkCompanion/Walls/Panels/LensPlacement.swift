import CoreGraphics

/// Where the magnifier sits: a circle wholly inside the image view and clear of the finger. Above the finger when
/// there is room; else beside it, on the side with more room; never below it, where the hand is. A view too small for
/// the full lens gets a smaller one, and one too small even for that gets none.
struct LensPlacement: Equatable {
    let center: CGPoint
    let diameter: CGFloat

    /// Between the finger's point and the lens's edge.
    static let gap: CGFloat = 24
    /// Between the lens and the image view's edge.
    static let margin: CGFloat = 4
    /// Smaller than this shows nothing worth a look.
    static let minimum: CGFloat = 56

    /// The lens for a finger at `finger` over an image view at `area` (same space); nil when no lens fits. A finger
    /// dragged past the view's edge keeps the lens at that edge, still on the side away from the finger.
    static func place(finger: CGPoint, in area: CGRect, size: CGFloat) -> LensPlacement? {
        let inner = area.insetBy(dx: margin, dy: margin)
        guard !inner.isNull, inner.width >= minimum, inner.height >= minimum else {
            return nil
        }
        // What fits on each side of the finger, never more than the view itself.
        let largest = min(size, inner.width, inner.height)
        let up = above(finger, inner, diameter: min(largest, finger.y - gap - inner.minY))
        if let up, up.diameter >= largest {
            return up
        }
        let leftRoom = finger.x - gap - inner.minX, rightRoom = inner.maxX - (finger.x + gap)
        let side = leftRoom >= rightRoom
            ? left(finger, inner, diameter: min(largest, leftRoom))
            : right(finger, inner, diameter: min(largest, rightRoom))
        // No full lens above: the side's when it is bigger, else the smaller one above.
        return [up, side].compactMap { $0 }.max { $0.diameter < $1.diameter }
    }

    private static func above(_ finger: CGPoint, _ inner: CGRect, diameter: CGFloat) -> LensPlacement? {
        guard diameter >= minimum else {
            return nil
        }
        let half = diameter / 2
        return LensPlacement(
            center: CGPoint(x: clamp(finger.x, inner.minX + half, inner.maxX - half), y: min(finger.y - gap - half, inner.maxY - half)),
            diameter: diameter)
    }

    private static func left(_ finger: CGPoint, _ inner: CGRect, diameter: CGFloat) -> LensPlacement? {
        guard diameter >= minimum else {
            return nil
        }
        let half = diameter / 2
        return LensPlacement(
            center: CGPoint(x: min(finger.x - gap - half, inner.maxX - half), y: clamp(finger.y, inner.minY + half, inner.maxY - half)),
            diameter: diameter)
    }

    private static func right(_ finger: CGPoint, _ inner: CGRect, diameter: CGFloat) -> LensPlacement? {
        guard diameter >= minimum else {
            return nil
        }
        let half = diameter / 2
        return LensPlacement(
            center: CGPoint(x: max(finger.x + gap + half, inner.minX + half), y: clamp(finger.y, inner.minY + half, inner.maxY - half)),
            diameter: diameter)
    }

    private static func clamp(_ value: CGFloat, _ low: CGFloat, _ high: CGFloat) -> CGFloat {
        min(max(value, low), max(high, low))
    }
}
