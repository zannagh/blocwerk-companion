/// A Walls page with unsaved changes asks before it is left. `back`: while the page shows, the swipe back does not
/// start and asks instead. `ask`: while the page is anywhere in the Walls stack (also with another tab showing), clearing
/// or replacing that stack (the Walls tab tapped again, Blocwerk or "All walls", Home, a wall link, an invite) runs `then`
/// only once the user agreed. The page sets both while it has such changes; `ask` ends when the page leaves the stack.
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

    /// The Walls stack changed: a page that is no longer in it asks nothing any more.
    static func stackChanged(containsGuardedPage: Bool) {
        if !containsGuardedPage {
            ask = nil
            back = nil
        }
    }
}
