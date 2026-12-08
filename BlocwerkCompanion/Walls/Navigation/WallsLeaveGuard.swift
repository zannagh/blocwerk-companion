/// A Walls page with unsaved changes asks before it is left: the swipe back does not start and `back` asks instead, and
/// before the Walls stack is cleared from outside it (the Walls tab tapped again, Home opening a wall) `ask` runs `then`
/// once the user agreed. The page sets both while it has such changes.
@MainActor
enum WallsLeaveGuard {
    static var ask: ((@escaping () -> Void) -> Void)?
    static var back: (() -> Void)?

    /// Runs `then`, after the page's question when one has unsaved changes.
    static func run(_ then: @escaping () -> Void) {
        if let ask {
            ask(then)
        } else {
            then()
        }
    }
}
