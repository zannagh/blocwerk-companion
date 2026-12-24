import Foundation

/// "Copy look": the first hold tapped gives its colour and grip type, every further one takes them.
extension HoldEditorSession {
    /// The hold to copy from, while it is there.
    var lookSource: EditedHold? {
        copiedHoldId.flatMap { id in model.holds.first { $0.id == id } }
    }

    func copyLook(at id: UUID) {
        guard let source = lookSource else {
            copiedHoldId = id
            return
        }
        guard id != source.id else {
            return
        }
        model.change(id) {
            $0.color = source.color
            $0.colorStillProposed = false
            // A foothold has no grip type, neither to give nor to take.
            if !source.isFoot, !$0.isFoot {
                $0.handType = source.handType
            }
        }
    }
}
