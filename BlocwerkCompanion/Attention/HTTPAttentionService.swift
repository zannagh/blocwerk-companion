import Foundation

/// The attention routes (contract 1.24.0), and the entries' own routes for the answers.
struct HTTPAttentionService: AttentionService {
    static let path = "/api/v1/me/attention"
    static let decided = "Somebody has decided this grade already."
    static let changed = "The votes have changed. Look at the grade discussion first."

    let client: APIClient

    private struct Counted: Decodable {
        let count: Int
    }

    func list() async throws -> AttentionList? {
        guard var list: AttentionList = try await client.offered(Self.path) else {
            return nil
        }
        for index in list.entries.indices {
            list.entries[index].seen = await votes(behind: list.entries[index])
        }
        return list
    }

    /// A failed read leaves them unknown: that dispute is then not answered until the list was read again.
    private func votes(behind entry: AttentionEntry) async -> [GradeVoteCount]? {
        guard let question = entry.disputedQuestion, let boulder = Self.boulderPath(entry) else {
            return nil
        }
        let votes = try? await HTTPGradeVoteService(client: client).votes(boulder)
        return votes?.laps.first { $0.lap == question.lap }?.votes
    }

    func count() async throws -> Int? {
        let counted: Counted? = try await client.offered("\(Self.path)/count")
        return counted?.count
    }

    func answer(_ entry: AttentionEntry, _ answer: AttentionAnswer) async throws {
        if let decision = answer.joinDecision {
            if let wall = entry.joinWallId {
                try await HTTPJoinRequestService(client: client).decide(wallId: wall, requestId: entry.entryId, decision)
            }
        } else if let question = entry.disputedQuestion, let boulder = Self.boulderPath(entry) {
            try await decide(boulder, question, seen: entry.seen, move: answer == .moveGrade)
        }
    }

    static func boulderPath(_ entry: AttentionEntry) -> String? {
        let boulder = WallPaths.id(entry.entryId)
        if let gym = entry.gymId {
            return "/api/v1/gyms/\(WallPaths.id(gym))/boulders/\(boulder)"
        }
        return entry.wallId.map { "/api/v1/walls/\(WallPaths.id($0))/boulders/\(boulder)" }
    }

    /// Reads the votes first: the list may be older than somebody else's decision, which must not be overridden.
    private func decide(
        _ boulder: String, _ question: AttentionGrade, seen: [GradeVoteCount]?, move: Bool
    ) async throws {
        let service = HTTPGradeVoteService(client: client)
        let block = try await service.votes(boulder).laps.first { $0.lap == question.lap }
        guard let block, block.disputed else {
            throw APIError.rejected(message: Self.decided)
        }
        guard block.setGrade == question.setGrade, block.leading?.grade == question.moveTo, block.votes == seen else {
            throw APIError.rejected(message: Self.changed)
        }
        _ = try await service.decide(boulder, GradeDecisionRequest(block: block, moveTo: move ? question.moveTo : nil))
    }
}
