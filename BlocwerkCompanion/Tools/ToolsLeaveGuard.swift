/// A Tools page with unsaved changes (Wall Training's labels) asks before the Tools tab, tapped again, clears the stack.
/// Separate from `WallsLeaveGuard.ask`, which may belong to a Walls page off screen.
@MainActor
enum ToolsLeaveGuard {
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
