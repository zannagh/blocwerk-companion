import Foundation
import Observation

/// The wall admin's hint "N holds seem to appear on two photos without a link", as on the web: a count, Review opens the
/// list, Link (the normal cross-panel link) or Not the same (remembered) answer one row each. Never links by itself.
@MainActor
@Observable
final class HoldLinkSuggestionsModel {
    private let source: HoldLinkSuggestionSource
    private(set) var suggestions: [HoldLinkSuggestion] = []
    private(set) var isBusy = false
    private(set) var failure: String?
    var isOpen = false
    /// Hidden until the wall is opened again (the hint's ×).
    var isDismissed = false

    init(source: HoldLinkSuggestionSource) {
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
        await run(suggestion) { try await source.link(suggestion) }
    }

    func reject(_ suggestion: HoldLinkSuggestion) async {
        await run(suggestion) { try await source.reject(suggestion) }
    }

    /// One answer at a time: a second tap while one is sent does nothing. A saved answer whose list the instance did not
    /// send (nil, its 204) is done: the row goes, and the list is read again when it can be, never failing the answer.
    private func run(_ answered: HoldLinkSuggestion, _ call: () async throws -> [HoldLinkSuggestion]?) async -> Bool {
        guard !isBusy else {
            return false
        }
        isBusy = true
        failure = nil
        defer { isBusy = false }
        do {
            if let pending = try await call() {
                suggestions = pending
            } else {
                suggestions.removeAll { $0 == answered }
                if let pending = try? await source.list() {
                    suggestions = pending
                }
            }
            return true
        } catch {
            failure = PanelLinkText.message(for: error)
            return false
        }
    }
}
