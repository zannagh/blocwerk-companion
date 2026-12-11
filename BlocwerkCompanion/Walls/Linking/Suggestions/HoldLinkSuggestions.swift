import Foundation

/// The answer of the suggestion routes: the suggestions still pending, closest first.
struct HoldLinkSuggestions: Codable, Hashable, Sendable {
    let suggestions: [HoldLinkSuggestion]
}
