import Foundation

/// The 3D link suggestions' routes (`/api/v1/walls/{w}/hold-link-suggestions`): the list, Link and Not the same. Each
/// answers the suggestions still pending.
extension APIClient {
    static func holdLinkSuggestionsPath(_ wallId: UUID, _ rest: String = "") -> String {
        "/api/v1/walls/\(WallPaths.id(wallId))/hold-link-suggestions" + rest
    }

    func holdLinkSuggestions(_ wallId: UUID) async throws -> [HoldLinkSuggestion] {
        try await suggestionCall(Self.holdLinkSuggestionsPath(wallId), body: nil)
    }

    func linkSuggestion(_ wallId: UUID, _ suggestion: HoldLinkSuggestion) async throws -> [HoldLinkSuggestion] {
        try await suggestionCall(Self.holdLinkSuggestionsPath(wallId, "/link"), body: Self.pair(suggestion))
    }

    func rejectSuggestion(_ wallId: UUID, _ suggestion: HoldLinkSuggestion) async throws -> [HoldLinkSuggestion] {
        try await suggestionCall(Self.holdLinkSuggestionsPath(wallId, "/reject"), body: Self.pair(suggestion))
    }

    private static func pair(_ suggestion: HoldLinkSuggestion) -> HoldLinkRequest {
        HoldLinkRequest(holdAId: suggestion.a.holdId, holdBId: suggestion.b.holdId)
    }

    /// GET without a body, POST with one; the instance's `{ message }` comes back as `APIError.rejected` (400, 403, 409).
    private func suggestionCall(_ path: String, body: HoldLinkRequest?) async throws -> [HoldLinkSuggestion] {
        let data = try body.map { try JSONEncoder().encode($0) }
        let (answer, http) = try await response(path, method: body == nil ? "GET" : "POST", body: data)
        if http.statusCode == 401 {
            await onUnauthorized()
            throw APIError.unauthorized
        }
        if (200..<300).contains(http.statusCode) {
            return try DocumentDecoder.decode(HoldLinkSuggestions.self, from: answer).suggestions
        }
        if let message = RefusalMessage.read(from: answer) {
            throw APIError.rejected(message: message)
        }
        throw APIError.status(http.statusCode)
    }
}
