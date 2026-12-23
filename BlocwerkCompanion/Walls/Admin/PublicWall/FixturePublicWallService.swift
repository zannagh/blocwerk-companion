import Foundation

/// A sample setting for screenshots (`-bwWallFixtures YES`); changes stay in memory.
actor FixturePublicWallService: PublicWallService {
    static let shared = FixturePublicWallService()

    private var current = PublicWallSetting(available: true, isPublic: false, switchedOn: true, leaderboardShown: false)

    func setting(wallId: UUID) async throws -> PublicWallSetting? {
        current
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
