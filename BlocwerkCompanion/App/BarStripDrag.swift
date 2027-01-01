import CoreGraphics

/// What a drag that started on the bar's hide strip means. A tap is not a drag: the strip's button takes it.
enum BarStripDrag: Equatable, Sendable {
    /// Clearly downwards: the bar folds.
    case fold
    /// In from the left edge, as the swipe back: the page goes back.
    case back
    case nothing

    /// As wide as the system's edge for the swipe back.
    static let edge: CGFloat = 24

    static func meaning(startX: CGFloat, translation: CGSize) -> BarStripDrag {
        let (across, down) = (translation.width, translation.height)
        if down >= 20, down > abs(across) * 2 {
            return .fold
        }
        if startX <= edge, across >= 80, across > abs(down) * 2 {
            return .back
        }
        return .nothing
    }
}
