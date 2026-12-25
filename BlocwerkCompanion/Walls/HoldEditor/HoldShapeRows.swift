import Foundation

/// What the Shape tool's sheet offers to do with the picked hold: cut it or join it, or for a virtual one, make it real
/// or join it with another virtual one. The latter needs an instance that knows how.
struct HoldShapeRows: Equatable {
    /// The rows for a virtual hold stand in place of cutting and joining.
    let isForVirtual: Bool
    /// The hold the rows act on; nil while they are disabled.
    let holdId: UUID?
    /// There is another virtual hold on this photo to join it with.
    let hasOtherVirtual: Bool
    /// Why something is disabled.
    let note: String?

    init(selected: EditedHold?, holds: [EditedHold], hasChanges: Bool, hasTools: Bool, takesVirtual: Bool) {
        let isVirtual = selected?.isVirtual == true
        let isSaved = selected.map { !$0.isNew } ?? false
        isForVirtual = isVirtual && isSaved && hasTools && takesVirtual
        let acts = isSaved && !hasChanges && hasTools && (isForVirtual || !isVirtual)
        holdId = acts ? selected?.id : nil
        hasOtherVirtual = holds.contains { $0.isVirtual && !$0.isNew && $0.id != selected?.id }
        if !hasTools {
            note = "Cutting and joining need your instance."
        } else if isForVirtual {
            note = hasChanges ? HoldToolsText.saveFirst : hasOtherVirtual ? nil : HoldToolsText.noOtherVirtual
        } else if isVirtual {
            note = "A virtual hold cannot be cut or joined here."
        } else if holdId == nil {
            note = hasChanges ? HoldToolsText.saveFirst : "Pick a saved hold first."
        } else {
            note = nil
        }
    }
}
