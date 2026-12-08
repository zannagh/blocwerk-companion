import XCTest

/// Drags as a finger makes them: a swipe in from the screen's left edge, and a sideways swipe that starts on an
/// element.
@MainActor
enum UITestSwipes {
    /// `height` is where on the screen, 0 at the top and 1 at the bottom. Slow, as a thumb moves: a `.fast`
    /// synthesized edge swipe snaps back even in the system's own Settings app, so it proves nothing about ours.
    static func edgeBack(in app: XCUIApplication, at height: CGFloat = 0.5) {
        let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0, dy: height)).withOffset(CGVector(dx: 2, dy: 0))
        let end = app.coordinate(withNormalizedOffset: CGVector(dx: 0.85, dy: height))
        start.press(forDuration: 0.01, thenDragTo: end, withVelocity: .slow, thenHoldForDuration: 0.05)
    }

    static func sideways(from element: XCUIElement, by dx: CGFloat) {
        let start = element.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        let end = start.withOffset(CGVector(dx: dx, dy: 0))
        start.press(forDuration: 0.05, thenDragTo: end, withVelocity: .default, thenHoldForDuration: 0.05)
    }
}
