import Foundation

/// A Walls page with unsaved changes asks before it is left. `back`: while the page shows, the swipe back does not
/// start and asks instead. `ask`: while the page is anywhere in the Walls stack (also with another tab showing), clearing
/// or replacing that stack (the Walls tab tapped again, Blocwerk or "All walls", Home, a wall link, an invite) runs `then`
/// only once the user agreed. The page sets both while it has such changes; `ask` ends when the page leaves the stack.
@MainActor
enum WallsLeaveGuard {
    static var ask: ((@escaping () -> Void) -> Void)?
    /// Set directly (the Walls pages), it belongs to no page token: a page that armed it before cannot clear it.
    static var back: (() -> Void)? {
        didSet {
            if !isArming {
                backOwner = nil
            }
        }
    }

    private static var backOwner: UUID?
    private static var isArming = false

    /// Sets `back` for the page `owner` (a page outside the Walls stack, such as Wall Training's project page).
    static func armBack(_ owner: UUID, _ back: (() -> Void)?) {
        isArming = true
        self.back = back
        isArming = false
        backOwner = back == nil ? nil : owner
    }

    /// Clears `back` only while it is still the one `owner` set: a page shown since keeps its own.
    static func releaseBack(_ owner: UUID) {
        if backOwner == owner {
            armBack(owner, nil)
        }
    }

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

    /// Shows the Walls tab first (`showWalls`), so the question of a page there is on screen, and asks on the next turn
    /// of the run loop, once the tab shows; `then` clears or replaces the stack only after the user agreed.
    static func showWallsThenRun(_ showWalls: () -> Void, then: @escaping () -> Void) {
        showWalls()
        Task { @MainActor in run(then) }
    }
}
