import Foundation

/// What the Mark tool says about the boulders.
extension HoldEditorSession {
    /// Which boulders the hold marked last flags, while the Mark tool is in the hand and the mark stands.
    var markNotice: String? {
        guard tool == .mark, let id = lastMarkedId, let hold = model.holds.first(where: { $0.id == id }) else {
            return nil
        }
        if model.unmarked.contains(id) {
            return HoldEditorText.takenBackNotice(hold)
        }
        guard model.marked.contains(id) else {
            return nil
        }
        return HoldEditorText.markNotice(hold, boulders: hold.boulders(in: model.uses))
    }
}
