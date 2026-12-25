import Foundation

/// The "Changed" mark as the reader sees it.
extension HoldEditorModel {
    /// Marked here, or marked as read and not taken back. An instance that cannot take a mark back gets it said again, so
    /// one that was read does not show.
    func isShownMarked(_ id: UUID) -> Bool {
        marked.contains(id) || (takesDirections && original[id]?.needsReview == true && !unmarked.contains(id))
    }

    /// Marked here on an instance that forgets the pull and squeeze of a marked hold.
    func losesDirections(_ id: UUID) -> Bool {
        takesDirections && marked.contains(id)
    }
}
