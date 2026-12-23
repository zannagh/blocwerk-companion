import CoreGraphics

/// Where the magnifier stands: straight above the finger, always, so the eye knows where to look. It lies over the
/// page above the photo, and what the screen's edge cuts off is not moved aside; the photo can be pulled away from its
/// edges instead (`ZoomableArea.pulls`).
struct LensPlacement: Equatable {
    let center: CGPoint
    let diameter: CGFloat

    /// Between the lens's lower edge and the finger's point, or the edge of what the finger draws with.
    static let gap: CGFloat = 24

    /// The lens for a finger at `finger` that covers `reach` around it (a brush's radius); nil when what it covers is
    /// as wide as the lens, which would show nothing more.
    static func place(finger: CGPoint, reach: CGFloat = 0, size: CGFloat) -> LensPlacement? {
        guard reach * 2 < size else {
            return nil
        }
        return LensPlacement(center: CGPoint(x: finger.x, y: finger.y - reach - gap - size / 2), diameter: size)
    }
}
