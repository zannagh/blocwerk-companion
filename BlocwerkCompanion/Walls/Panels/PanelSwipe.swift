import CoreGraphics

/// A swipe over a boulder's photo to the neighbouring panel, as the web's: at least 70 pt of travel, or a flick of
/// 55 pt, and mostly along one axis. Swiping left shows the panel to the right (the photo follows the finger).
enum PanelSwipe {
    static let travel: CGFloat = 70
    static let flick: CGFloat = 55

    /// The step (columns, rows) a drag asks for, or nil. Up and down only count where `allowsVertical` (full screen;
    /// on the page a vertical drag scrolls it). A drag that starts in an edge swipe's strip (`startX` within
    /// `ForwardSwipeMath.edge` of either side of a screen `width` wide) belongs to the edge swipe, not here.
    static func step(
        translation: CGSize, predicted: CGSize, allowsVertical: Bool, startX: CGFloat, width: CGFloat
    ) -> (dCol: Int, dRow: Int)? {
        guard startX >= ForwardSwipeMath.edge, startX <= width - ForwardSwipeMath.edge else {
            return nil
        }
        let dx = translation.width
        let dy = translation.height
        if abs(dx) > 2 * abs(dy), counts(dx, predicted: predicted.width) {
            return (dx < 0 ? 1 : -1, 0)
        }
        if allowsVertical, abs(dy) > 2 * abs(dx), counts(dy, predicted: predicted.height) {
            return (0, dy < 0 ? 1 : -1)
        }
        return nil
    }

    private static func counts(_ moved: CGFloat, predicted: CGFloat) -> Bool {
        abs(moved) >= travel || (abs(moved) >= flick && abs(predicted) >= 2 * travel && predicted.sign == moved.sign)
    }
}
