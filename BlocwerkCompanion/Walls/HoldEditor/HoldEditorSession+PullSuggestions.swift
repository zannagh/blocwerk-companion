import Foundation

/// The pull directions a model suggests, while the "Pull" tool draws pulls: to keep, to draw otherwise or to remove. All of
/// it is an edit like any other.
extension HoldEditorSession {
    var suggestedPulls: [ProposedPull] {
        shownHolds.compactMap(\.proposedPull)
    }

    func keepSuggestedPull() {
        if let hold = model.selected {
            model.change(hold.id) { $0.keepSuggestion() }
        }
    }

    func removeSuggestedPull() {
        if let hold = model.selected {
            model.change(hold.id) { $0.proposedPull = nil }
        }
    }

    /// Those that are no guess, as one step.
    func keepSurePulls() {
        model.beginStep()
        for hold in shownHolds where hold.proposedPull?.isSure == true {
            model.change(hold.id) { $0.keepSuggestion() }
        }
        model.endStep()
    }
}
