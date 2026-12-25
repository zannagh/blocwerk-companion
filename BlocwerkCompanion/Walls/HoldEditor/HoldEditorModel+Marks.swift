import Foundation

/// The "Changed" mark as the reader sees it.
extension HoldEditorModel {
    /// Marked here, or marked as read and not taken back.
    func isShownMarked(_ id: UUID) -> Bool {
        marked.contains(id) || (original[id]?.needsReview == true && !unmarked.contains(id))
    }

    /// Marked as read, on an instance that cannot take a mark back. Marking it once more would not take it back either, but
    /// the instance would forget the hold's pull direction and squeeze.
    func isMarkFixed(_ id: UUID) -> Bool {
        !takesDirections && original[id]?.needsReview == true && !marked.contains(id)
    }

    /// Marked here on an instance that forgets the pull and squeeze of a marked hold.
    func losesDirections(_ id: UUID) -> Bool {
        takesDirections && marked.contains(id)
    }
}
