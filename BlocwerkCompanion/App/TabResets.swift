import Observation
import SwiftUI

extension EnvironmentValues {
    /// Opens My Walls (the brand in the top bar); nil where the bar is not part of the tabs.
    @Entry var goToWalls: (() -> Void)?

    /// Opens the gyms on the Walls tab. Nil where there are no tabs.
    @Entry var openGyms: (() -> Void)?

    /// Opens a gym's page on the Walls tab. Nil where there are no tabs.
    @Entry var openGym: ((UUID) -> Void)?

    /// Opens the session page, from anywhere: Activity's "Go to session" and the end of "Start session". Nil where there
    /// are no tabs.
    @Entry var openSession: (() -> Void)?

    /// Opens a wall, or a boulder on it, on the Walls tab. Nil where there are no tabs.
    @Entry var openOnWalls: ((WallRequest) -> Void)?

    /// Opens an activity on the Activity tab. Nil outside it.
    @Entry var openActivity: ((UUID) -> Void)?

    /// Opens the Profile at what visitors of public walls see of you. Nil where there are no tabs.
    @Entry var openPublicSharing: (() -> Void)?

    /// Scrolls the Profile to its public walls card. Nil outside it.
    @Entry var revealPublicSharing: (() -> Void)?

    /// Shows pages of the Walls tab, from its list on. Nil where there are no tabs.
    @Entry var openWallPages: (([WallRoute]) -> Void)?

    /// Ends the live session with this id and asks how it was. Nil where there are no tabs.
    @Entry var endSession: ((UUID) async -> SessionEndResult)?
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
