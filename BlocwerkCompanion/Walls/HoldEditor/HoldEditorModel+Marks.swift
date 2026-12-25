import Foundation

/// What a "Changed" mark does to the directions and the product.
extension HoldEditorModel {
    /// Marked here on an instance that forgets the pull, squeeze and product of a marked hold.
    func losesAtMark(_ id: UUID) -> Bool {
        takesDirections && marked.contains(id)
    }
}
