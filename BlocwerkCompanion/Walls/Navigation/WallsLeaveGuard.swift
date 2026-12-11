import Foundation

/// A Walls page with unsaved changes asks before it is left. `back`: while the page shows, the swipe back does not
/// start and asks instead. `ask`: while the page is anywhere in the Walls stack (also with another tab showing), clearing
/// or replacing that stack (the Walls tab tapped again, Blocwerk or "All walls", Home, a wall link, an invite) runs `then`
/// only once the user agreed. The page sets both while it has such changes; `ask` ends when the page leaves the stack.
@MainActor
enum WallsLeaveGuard {
    static var ask: ((@escaping () -> Void) -> Void)?
    /// Set directly, it belongs to no page: a page that armed it before cannot clear it, and a change of the Walls
    /// stack clears it.
    static var back: (() -> Void)? {
        didSet {
            if !isArming {
                backOwner = nil
                backIsWalls = true
            }
        }
    }

    private static var backOwner: UUID?
    /// The guard belongs to a page of the Walls stack (or to no page): a change of that stack may clear it.
    private static var backIsWalls = true
    private static var isArming = false

    /// Sets `back` for the page `owner` (clearing it, `nil`, leaves a guard another page holds); `walls` for a page of the Walls stack (the hold editor), false for one
    /// elsewhere (Wall Training's project page on the Tools tab), whose guard a change of the Walls stack leaves alone.
    static func armBack(_ owner: UUID, _ back: (() -> Void)?, walls: Bool = false) {
        // Clearing is the page's own business: another page's guard stays, e.g. a save finishing off screen.
        if back == nil, let held = backOwner, held != owner {
            return
        }
        isArming = true
        self.back = back
        isArming = false
        backOwner = back == nil ? nil : owner
        backIsWalls = back == nil || walls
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
        // Only the Walls stack's own guard: a page on another tab keeps its question.
        if !containsGuardedPage {
            ask = nil
            if backIsWalls {
                back = nil
            }
        }
    }

    /// Shows the Walls tab first (`showWalls`), so the question of a page there is on screen, and asks on the next turn
    /// of the run loop, once the tab shows; `then` clears or replaces the stack only after the user agreed.
    static func showWallsThenRun(_ showWalls: () -> Void, then: @escaping () -> Void) {
        showWalls()
        Task { @MainActor in run(then) }
    }
}
