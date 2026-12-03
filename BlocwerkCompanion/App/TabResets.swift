import Observation
import SwiftUI

extension EnvironmentValues {
    /// Opens My Walls (the brand in the top bar); nil where the bar is not part of the tabs.
    @Entry var goToWalls: (() -> Void)?

    /// Opens the session page, from anywhere: Activity's "Go to session" and the end of "Start session". Nil where there
    /// are no tabs.
    @Entry var openSession: (() -> Void)?

    /// Opens a wall, or a boulder on it, on the Walls tab. Nil where there are no tabs.
    @Entry var openOnWalls: ((WallRequest) -> Void)?

    /// Ends the live session and asks how it was; answers why that did not work. Nil where there are no tabs.
    @Entry var endSession: (() async -> String?)?
}

/// Which tab asked to go back to its first page: tapping the bar item of the tab already shown. Each tab watches its own
/// count and empties its navigation stack when it changes.
@MainActor
@Observable
final class TabResets {
    private var counts: [AppTab: Int] = [:]

    func count(_ tab: AppTab) -> Int {
        counts[tab, default: 0]
    }

    func reset(_ tab: AppTab) {
        counts[tab, default: 0] += 1
    }
}
