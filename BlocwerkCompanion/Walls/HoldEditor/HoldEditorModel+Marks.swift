import Foundation

/// What a "Changed" mark says and does.
extension HoldEditorModel {
    /// Marked here on an instance that forgets the pull, squeeze and product of a marked hold.
    func losesAtMark(_ id: UUID) -> Bool {
        takesDirections && marked.contains(id)
    }

    /// The hold counts as changed once this is saved: marked here, or before and not taken back.
    func isMarked(_ hold: EditedHold) -> Bool {
        marked.contains(hold.id) || (hold.isMarkedChanged == true && !unmarked.contains(hold.id))
    }

    /// All of them, for the photo while the Mark tool is in the hand: a tap there takes one back.
    var allMarked: [UUID] {
        holds.filter(isMarked).map(\.id)
    }

    func mark(of hold: EditedHold) -> HoldMark {
        if marked.contains(hold.id) {
            return .new
        }
        if unmarked.contains(hold.id) {
            return .takenBack
        }
        // An older instance only says that the hold is to be reviewed.
        return hold.isMarkedChanged ?? hold.needsReview ? .saved : .none
    }
}
