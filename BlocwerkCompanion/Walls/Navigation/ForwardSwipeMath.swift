import CoreGraphics

/// The swipe forward's geometry, apart from the generic view so it can be tested.
enum ForwardSwipeMath {
    /// How far in from either screen edge the edge swipes start (back on the left, forward on the right); other
    /// swipes (a boulder photo's panels) leave touches there alone.
    static let edge: CGFloat = 20

    /// The incoming page's leading edge for a drag `translation` points to the right (negative: leftwards).
    static func shift(width: CGFloat, translation: CGFloat) -> CGFloat {
        min(max(width + translation, 0), width)
    }

    /// Whether letting go pushes the page: dragged (or flicked) over a third of the width to the left.
    static func commits(width: CGFloat, predicted: CGFloat) -> Bool {
        -predicted > width / 3
    }
}
