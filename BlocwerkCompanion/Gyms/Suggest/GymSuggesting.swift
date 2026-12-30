import Foundation

/// Suggesting a gym for the instance to add, and the reader's own suggestions.
protocol GymSuggesting: Sendable {
    /// Newest first; nil from an instance without the route.
    func suggestions() async throws -> [GymSuggestion]?
    func suggest(_ draft: GymSuggestionDraft) async throws
    /// Takes a waiting one back.
    func takeBack(suggestion id: UUID) async throws
}

extension GymSuggesting {
    func suggestions() async throws -> [GymSuggestion]? { nil }
    func suggest(_ draft: GymSuggestionDraft) async throws { throw APIError.status(404) }
    func takeBack(suggestion id: UUID) async throws { throw APIError.status(404) }
}

extension APIGymService {
    func suggestions() async throws -> [GymSuggestion]? {
        let found: Suggestions? = try await client.getOptional(GymPaths.suggestions)
        return found?.requests
    }

    func suggest(_ draft: GymSuggestionDraft) async throws {
        try await client.wordedAction("POST", GymPaths.suggestions, body: draft)
    }

    func takeBack(suggestion id: UUID) async throws {
        try await client.wordedAction("DELETE", "\(GymPaths.suggestions)/\(WallPaths.id(id))")
    }

    private struct Suggestions: Decodable {
        let requests: [GymSuggestion]
    }
}

extension GymPaths {
    static let suggestions = "\(gyms)/requests"
}
