import Foundation

/// The 3D link suggestions' routes (`/api/v1/walls/{w}/hold-link-suggestions`): the list, Link and Not the same. Each
/// answers the suggestions still pending; a write that was saved while the list could not be read after it answers 204,
/// and the list is then read on its own.
extension APIClient {
    static func holdLinkSuggestionsPath(_ wallId: UUID, _ rest: String = "") -> String {
        "/api/v1/walls/\(WallPaths.id(wallId))/hold-link-suggestions" + rest
    }

    func holdLinkSuggestions(_ wallId: UUID) async throws -> [HoldLinkSuggestion] {
        try await suggestionCall(Self.holdLinkSuggestionsPath(wallId), method: "GET", body: nil) ?? []
    }

    func linkSuggestion(_ wallId: UUID, _ suggestion: HoldLinkSuggestion) async throws -> [HoldLinkSuggestion] {
        try await answer(wallId, "/link", suggestion)
    }

    func rejectSuggestion(_ wallId: UUID, _ suggestion: HoldLinkSuggestion) async throws -> [HoldLinkSuggestion] {
        try await answer(wallId, "/reject", suggestion)
    }

    private func answer(_ wallId: UUID, _ route: String, _ suggestion: HoldLinkSuggestion) async throws -> [HoldLinkSuggestion] {
        let pair = HoldLinkRequest(holdAId: suggestion.a.holdId, holdBId: suggestion.b.holdId)
        let pending = try await suggestionCall(
            Self.holdLinkSuggestionsPath(wallId, route), method: "POST", body: try JSONEncoder().encode(pair))
        if let pending {
            return pending
        }
        return try await holdLinkSuggestions(wallId)
    }

    /// The suggestions, nil for a 204; the instance's `{ message }` comes back as `APIError.rejected` (400, 403, 409).
    private func suggestionCall(_ path: String, method: String, body: Data?) async throws -> [HoldLinkSuggestion]? {
        let (data, http) = try await response(path, method: method, body: body)
        if http.statusCode == 401 {
            await onUnauthorized()
            throw APIError.unauthorized
        }
        if http.statusCode == 204 {
            return nil
        }
        if (200..<300).contains(http.statusCode) {
            return try DocumentDecoder.decode(HoldLinkSuggestions.self, from: data).suggestions
        }
        if let message = RefusalMessage.read(from: data) {
            throw APIError.rejected(message: message)
        }
        throw APIError.status(http.statusCode)
    }
}
