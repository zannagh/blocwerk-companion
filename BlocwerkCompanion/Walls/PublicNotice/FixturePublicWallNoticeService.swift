import Foundation

/// A sample notice for screenshots (`-bwProfileFixtures YES`); nothing is saved.
struct FixturePublicWallNoticeService: PublicWallNoticeService {
    func notice() async throws -> PublicWallNotice? {
        PublicWallNotice(
            walls: ["Home Wall"], sharesInfo: false, leftOut: false, commentsSince: nil, asOf: "2026-01-01T00:00:00+00:00")
    }

    func markSeen(asOf: String) async throws {}
}
