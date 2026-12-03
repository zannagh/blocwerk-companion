import Foundation

/// The panel the question preselects. Only a suggestion: nothing is stored until the reader confirms it.
struct PanelGuess: Hashable, Sendable {
    let cell: PanelCell
    let reason: PanelGuessReason
}
