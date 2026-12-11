import Foundation
import Observation

/// The wall admin's hint "N holds seem to appear on two photos without a link", as on the web: a count, Review opens the
/// list, Link (the normal cross-panel link) or Not the same (remembered) answer one row each. Never links by itself.
@MainActor
@Observable
final class HoldLinkSuggestionsModel {
    /// Where the suggestions are read and answered; each call answers the ones still pending.
    struct Source: Sendable {
        let list: @Sendable () async throws -> [HoldLinkSuggestion]
        let link: @Sendable (HoldLinkSuggestion) async throws -> [HoldLinkSuggestion]
        let reject: @Sendable (HoldLinkSuggestion) async throws -> [HoldLinkSuggestion]

        static func instance(_ client: APIClient, wallId: UUID) -> Source {
            Source(
                list: { try await client.holdLinkSuggestions(wallId) },
                link: { try await client.linkSuggestion(wallId, $0) },
                reject: { try await client.rejectSuggestion(wallId, $0) })
        }
    }

    private let source: Source
    private(set) var suggestions: [HoldLinkSuggestion] = []
    private(set) var isBusy = false
    private(set) var failure: String?
    var isOpen = false
    /// Hidden until the wall is opened again (the hint's ×).
    var isDismissed = false

    init(source: Source) {
        self.source = source
    }

    /// The hint shows while suggestions wait and it was not dismissed.
    var showsHint: Bool {
        !suggestions.isEmpty && !isDismissed
    }

    var hintText: String {
        suggestions.count == 1
            ? "1 hold seems to appear on two photos without a link."
            : "\(suggestions.count) holds seem to appear on two photos without a link."
    }

    /// Reads the suggestions; an instance without the route or a refusal leaves the hint hidden, as the web's count does.
    func load() async {
        do {
            suggestions = try await source.list()
        } catch {
            suggestions = []
        }
    }

    /// Answers Link and returns whether it was linked (the wall's link facts change then).
    @discardableResult
    func link(_ suggestion: HoldLinkSuggestion) async -> Bool {
        await run { try await source.link(suggestion) }
    }

    func reject(_ suggestion: HoldLinkSuggestion) async {
        await run { try await source.reject(suggestion) }
    }

    private func run(_ call: () async throws -> [HoldLinkSuggestion]) async -> Bool {
        isBusy = true
        failure = nil
        defer { isBusy = false }
        do {
            suggestions = try await call()
            return true
        } catch {
            failure = PanelLinkText.message(for: error)
            return false
        }
    }
}
