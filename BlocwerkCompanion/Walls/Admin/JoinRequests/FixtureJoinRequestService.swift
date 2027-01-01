import Foundation

/// Sample requests for screenshots (`-bwWallFixtures YES`); a decision takes the request off the list in memory.
actor FixtureJoinRequestService: JoinRequestService {
    static let shared = FixtureJoinRequestService()

    private var waiting = [
        JoinRequest(
            id: UUID(), name: "Sam Sender", nameIsTheirOwnChoice: false, accountAgeDays: 210,
            note: "I climb here on Sundays with Jo.", createdAt: .now.addingTimeInterval(-90_000),
            email: "sam.sender@example.com", emailConfirmed: true),
        JoinRequest(
            id: UUID(), name: "Kim Newcomer", nameIsTheirOwnChoice: false, accountAgeDays: 12, note: nil,
            createdAt: .now.addingTimeInterval(-40_000), email: "kim.newcomer@example.com", emailConfirmed: false),
        JoinRequest(
            id: UUID(), name: "Robin", nameIsTheirOwnChoice: true, accountAgeDays: 3, note: nil,
            createdAt: .now.addingTimeInterval(-3_600)),
        JoinRequest(
            id: UUID(), name: "Someone who keeps their name private", nameIsTheirOwnChoice: false, accountAgeDays: 0,
            note: nil, createdAt: .now),
    ]

    private var barred = [
        BlockedRequester(id: UUID(), name: "Alex Example", accountAgeDays: 400, blockedAt: .now.addingTimeInterval(-2_000_000))
    ]

    func pending(wallId: UUID) async throws -> [JoinRequest]? {
        waiting
    }

    func decide(wallId: UUID, requestId: UUID, _ decision: JoinRequestDecision) async throws {
        if decision == .declineAndBlock, let request = waiting.first(where: { $0.id == requestId }) {
            barred.insert(
                BlockedRequester(id: request.id, name: request.name, accountAgeDays: request.accountAgeDays, blockedAt: .now), at: 0)
        }
        waiting.removeAll { $0.id == requestId }
    }

    func blocked(wallId: UUID) async throws -> [BlockedRequester]? {
        barred
    }

    func unblock(wallId: UUID, requestId: UUID) async throws {
        barred.removeAll { $0.id == requestId }
    }
}
