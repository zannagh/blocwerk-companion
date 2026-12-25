import Foundation

/// "Copy look": the first hold tapped gives what is ticked, every further one takes it.
extension HoldEditorSession {
    /// The hold to copy from, while it is there.
    var lookSource: EditedHold? {
        copiedHoldId.flatMap { id in model.holds.first { $0.id == id } }
    }

    func copyLook(at id: UUID) {
        guard !copiedParts.isEmpty else {
            return
        }
        guard let source = lookSource else {
            copiedHoldId = id
            return
        }
        guard id != source.id else {
            return
        }
        model.change(id) { $0.take(copiedParts, of: source) }
    }
}
