import CoreGraphics

/// The swipe-to-delete row's geometry, apart from the view so it can be tested: when a drag may start, how far the
/// row slides, and whether letting go leaves the bin showing. `reveal` is the bin's width, which grows with Dynamic
/// Type.
enum SwipeRowMath {
    /// The bin's width at the default text size.
    static let reveal: CGFloat = 76

    /// A drag may start when it runs more sideways than up or down, does not start in the swipe back's strip, and
    /// goes left (or either way once the bin shows, to close it).
    static func mayBegin(startX: CGFloat, velocity: CGVector, isOpen: Bool) -> Bool {
        startX >= SwipeBackRule.edge && abs(velocity.dx) > abs(velocity.dy) && (velocity.dx < 0 || isOpen)
    }

    /// The row's offset for a drag of `translation` points: never right of its place, and past the bin it follows
    /// the finger at a third of the pace.
    static func offset(translation: CGFloat, wasOpen: Bool, reveal: CGFloat = reveal) -> CGFloat {
        let raw = (wasOpen ? -reveal : 0) + translation
        if raw > 0 {
            return 0
        }
        if raw < -reveal {
            return -reveal + (raw + reveal) / 3
        }
        return raw
    }

    /// Whether the bin stays showing on letting go: dragged (or flicked) past half its width.
    static func opens(translation: CGFloat, velocity: CGFloat, wasOpen: Bool, reveal: CGFloat = reveal) -> Bool {
        offset(translation: translation, wasOpen: wasOpen, reveal: reveal) + velocity * 0.15 < -reveal / 2
    }
}
