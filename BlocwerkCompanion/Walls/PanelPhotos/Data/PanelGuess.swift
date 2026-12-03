import Foundation

/// The panel the question preselects. Only a suggestion: nothing is stored until the reader confirms it.
struct PanelGuess: Hashable, Sendable {
    let cell: PanelCell
    let reason: PanelGuessReason

    /// The panel to select for the reader; a second photo of a panel is theirs to choose.
    var preselected: PanelCell? {
        reason == .repeated ? nil : cell
    }
}
