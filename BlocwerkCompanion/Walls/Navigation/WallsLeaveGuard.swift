/// A Walls page with unsaved changes asks before the Walls stack is cleared from outside it (the Walls tab tapped
/// again, Home opening a wall): it sets `ask` while it has such changes, and runs `then` once the user agreed.
@MainActor
enum WallsLeaveGuard {
    static var ask: ((@escaping () -> Void) -> Void)?

    /// Runs `then`, after the page's question when one has unsaved changes.
    static func run(_ then: @escaping () -> Void) {
        if let ask {
            ask(then)
        } else {
            then()
        }
    }
}
