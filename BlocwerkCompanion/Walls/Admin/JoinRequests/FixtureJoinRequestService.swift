import Foundation

/// Sample requests for screenshots (`-bwWallFixtures YES`); a decision takes the request off the list in memory.
actor FixtureJoinRequestService: JoinRequestService {
    static let shared = FixtureJoinRequestService()

    private var waiting = [
        JoinRequest(
            id: UUID(), name: "Sam Sender", nameIsTheirOwnChoice: false, accountAgeDays: 210,
            note: "I climb here on Sundays with Jo.", createdAt: .now.addingTimeInterval(-90_000)),
        JoinRequest(
            id: UUID(), name: "Robin", nameIsTheirOwnChoice: true, accountAgeDays: 3, note: nil,
            createdAt: .now.addingTimeInterval(-3_600)),
        JoinRequest(
            id: UUID(), name: "Someone who keeps their name private", nameIsTheirOwnChoice: false, accountAgeDays: 0,
            note: nil, createdAt: .now),
    ]

    func pending(wallId: UUID) async throws -> [JoinRequest]? {
        waiting
    }

    func decide(wallId: UUID, requestId: UUID, _ decision: JoinRequestDecision) async throws {
        waiting.removeAll { $0.id == requestId }
    }
}
