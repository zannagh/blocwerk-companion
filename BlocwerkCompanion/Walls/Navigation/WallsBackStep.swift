import Foundation

/// A step back inside a Walls page before the page itself is left: the swipe back from the left edge first asks the
/// page that registered here (the wall page's boulder browser goes up one level, as the web's back does), and pops the
/// page only when the step had nothing to do. The page registers while it shows and unregisters when it leaves.
@MainActor
enum WallsBackStep {
    private static var current: (owner: UUID, step: () -> Bool)?

    /// `step` goes back one level and says whether it did.
    static func register(_ owner: UUID, step: @escaping () -> Bool) {
        current = (owner, step)
    }

    /// Ends the owner's step; a newer page's step stays.
    static func unregister(_ owner: UUID) {
        if current?.owner == owner {
            current = nil
        }
    }

    /// Runs the registered step: true when it went back a level, so the page stays.
    static func take() -> Bool {
        current?.step() ?? false
    }
}
