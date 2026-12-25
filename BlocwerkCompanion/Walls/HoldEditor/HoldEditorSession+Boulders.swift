import Foundation

/// What the Mark tool says about the boulders.
extension HoldEditorSession {
    /// Which boulders the hold marked last flags, while the Mark tool is in the hand and the mark stands.
    var markNotice: String? {
        guard tool == .mark, let id = lastMarkedId, model.marked.contains(id),
              let hold = model.holds.first(where: { $0.id == id }) else {
            return nil
        }
        return HoldEditorText.markNotice(hold, boulders: hold.boulders(in: model.uses))
    }
}
