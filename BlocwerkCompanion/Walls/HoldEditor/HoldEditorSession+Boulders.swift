import Foundation

/// What the Mark tool says about the boulders.
extension HoldEditorSession {
    /// Which boulders the hold marked last flags, or that its mark is taken back, while the Mark tool is in the hand.
    var markNotice: String? {
        guard tool == .mark, let id = lastMarkedId, let hold = model.holds.first(where: { $0.id == id }) else {
            return nil
        }
        switch model.mark(of: hold) {
        case .new: return HoldEditorText.markNotice(hold, says: HoldEditorText.review(hold.boulders(in: model.uses)))
        case .takenBack: return HoldEditorText.markNotice(hold, says: HoldEditorText.takenBack)
        case .none, .saved: return nil
        }
    }
}
