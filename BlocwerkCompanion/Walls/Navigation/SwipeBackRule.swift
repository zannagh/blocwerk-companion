import CoreGraphics

/// The system's swipe back: when it may start, and the strip along the screen's left edge that is its own (other
/// horizontal drags that start there leave it alone).
enum SwipeBackRule {
    static let edge: CGFloat = 20

    /// There is a page to go back to and no push or pop is running.
    static func mayBegin(pages: Int, isTransitioning: Bool) -> Bool {
        pages > 1 && !isTransitioning
    }
}
