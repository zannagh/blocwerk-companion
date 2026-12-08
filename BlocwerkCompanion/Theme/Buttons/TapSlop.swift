import CoreGraphics

/// How far a touch may wander and still be a tap: past this it is a swipe, and a button it started on does not fire.
enum TapSlop {
    static let distance: CGFloat = 10

    static func staysPut(from start: CGPoint, to now: CGPoint) -> Bool {
        hypot(now.x - start.x, now.y - start.y) <= distance
    }
}
