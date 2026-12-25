import Foundation

/// What a "Changed" mark does to the directions.
extension HoldEditorModel {
    /// Marked here on an instance that forgets the pull and squeeze of a marked hold.
    func losesDirections(_ id: UUID) -> Bool {
        takesDirections && marked.contains(id)
    }
}
