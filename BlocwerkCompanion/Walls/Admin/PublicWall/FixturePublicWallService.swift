import Foundation

/// A sample setting for screenshots (`-bwWallFixtures YES`); changes stay in memory.
actor FixturePublicWallService: PublicWallService {
    static let shared = FixturePublicWallService()

    private var current = PublicWallSetting(available: true, isPublic: false, switchedOn: true, leaderboardShown: false)

    /// With `-bwTabSamples gyms` the sample walls stand in a gym, and a gym's wall has no such setting.
    func setting(wallId: UUID) async throws -> PublicWallSetting? {
        if DebugLaunch.tabSamples?.contains("gyms") == true {
            return PublicWallSetting(available: false, isPublic: false)
        }
        return current
    }

    func change(wallId: UUID, _ change: PublicWallChange) async throws -> PublicWallSetting {
        current = PublicWallSetting(available: true, isPublic: change.isPublic, switchedOn: true, leaderboardShown: false)
        return current
    }

    func showLeaderboard(wallId: UUID, _ shown: Bool) async throws -> PublicWallSetting {
        current.leaderboardShown = shown
        return current
    }
}
