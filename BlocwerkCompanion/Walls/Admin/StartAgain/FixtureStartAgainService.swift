import Foundation

/// A sample offer for screenshots (`-bwWallFixtures YES`); gone once it was taken.
actor FixtureStartAgainService: StartAgainService {
    static let shared = FixtureStartAgainService()

    private var current: StartAgainOffer? = StartAgainOffer(scanId: UUID(), panels: 2, holds: 148, angle: 30, stopped: nil)

    func offer(wallId: UUID) async throws -> StartAgainOffer? {
        current
    }

    func startAgain(wallId: UUID, scanId: UUID) async throws {
        current = nil
    }
}
