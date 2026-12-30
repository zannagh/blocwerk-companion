/// The prompts for a direction.
extension HoldEditorText {
    static let pullPrompt = "Drag from the hold the way it is pulled."
    static let squeezePrompt = "Drag across the hold from thumb to fingers."
    static let pullChoose = "Drag from a hold's middle, or tap a hold first."
    static let pullAim = "Tap where it is pulled toward."
    static let squeezeAcross = "Drag across a pinch, thumb to fingers."
    static let pullNeedsSave = "Save the new hold first."

    /// Of the chosen hold's suggestion, before what can be done with it.
    static func suggestion(_ suggested: ProposedPull) -> String {
        switch suggested.direction {
        case .sure?: "Suggested, not set yet:"
        case .unsure?: "A guess, not set yet:"
        case .unknown?, nil: "No direction was found for this hold (?):"
        }
    }

    /// While no hold is chosen, also those without room for an arrow; nil without an arrow among them.
    static func suggestions(_ suggested: [ProposedPull]) -> String? {
        let arrows = suggested.count { $0.direction != nil && $0.direction != .unknown }
        guard arrows > 0 else {
            return nil
        }
        return (arrows == 1 ? "1 direction is" : "\(arrows) directions are")
            + " suggested (blue, dashed for a guess). Tap a hold to keep or remove its own."
    }

    static func keepSure(_ count: Int) -> String {
        count == 1 ? "Keep the 1 sure one" : "Keep all \(count) sure ones"
    }

    /// After a save, for kept suggestions that somebody had set, removed or replaced meanwhile.
    static func suggestionGone(_ count: Int) -> String {
        count == 1
            ? "The suggested direction of 1 hold was gone meanwhile, so it was not set."
            : "The suggested directions of \(count) holds were gone meanwhile, so they were not set."
    }
}
