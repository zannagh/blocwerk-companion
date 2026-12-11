import Foundation

/// Where the suggestions are read and answered; each call answers the ones still pending.
struct HoldLinkSuggestionSource: Sendable {
    let list: @Sendable () async throws -> [HoldLinkSuggestion]
    /// The suggestions still pending, or nil when the answer was saved but the list did not come with it.
    let link: @Sendable (HoldLinkSuggestion) async throws -> [HoldLinkSuggestion]?
    let reject: @Sendable (HoldLinkSuggestion) async throws -> [HoldLinkSuggestion]?

    static func instance(_ client: APIClient, wallId: UUID) -> HoldLinkSuggestionSource {
        HoldLinkSuggestionSource(
            list: { try await client.holdLinkSuggestions(wallId) },
            link: { try await client.linkSuggestion(wallId, $0) },
            reject: { try await client.rejectSuggestion(wallId, $0) })
    }
}
