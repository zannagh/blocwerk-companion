import Foundation

/// Saying what the picked hold sits on.
extension HoldEditorSession {
    /// The picked hold while it waits for a tap on the one it sits on; the prompt takes the card's place.
    var pickingBase: EditedHold? {
        carded.flatMap { $0.id == model.basePick ? $0 : nil }
    }

    func startBasePick() {
        basePickRefusal = nil
        model.basePick = model.selectedId
    }

    func cancelBasePick() {
        basePickRefusal = nil
        model.basePick = nil
    }

    /// The tapped hold is the base. Beside every hold a tap does nothing: the question stays.
    func putPicked(_ upper: EditedHold, on lower: UUID?) {
        guard let lower else {
            return
        }
        guard !HoldPile(model.holds).wouldLoop(upper.id, on: lower) else {
            basePickRefusal = HoldEditorText.baseRefused
            return
        }
        model.change(upper.id) { $0.base = .on(lower) }
        cancelBasePick()
    }
}
