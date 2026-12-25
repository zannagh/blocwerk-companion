import Foundation

/// Undo and redo say what they did.
extension HoldEditorSession {
    /// How long the words stay.
    static let stepNoticeTime = Duration.seconds(4)

    /// The last step's words, while nothing else was done since.
    var stepNotice: HoldStepNotice? {
        lastStep.flatMap { step in
            let isUnchanged = !model.history.isOpen && step.steps == model.history.steps
            let isCurrent = !step.isOver && isUnchanged && step.pickedId == model.selectedId
            return isCurrent ? step : nil
        }
    }

    /// Makes an undo or redo and tells it.
    func takeStep(isRedo: Bool) {
        let from = model.snapshot
        if isRedo {
            model.redo()
        } else {
            model.undo()
        }
        let now = model.snapshot
        guard from != now else {
            return
        }
        // The words and places are the edit's: for an undo it led from what is there now to what was there.
        let step = HoldEditorStep(before: isRedo ? from : now, after: isRedo ? now : from)
        let spot = isRedo ? step.placeAfter ?? step.placeBefore : step.placeBefore ?? step.placeAfter
        lastStep = HoldStepNotice(
            id: (lastStep?.id ?? 0) + 1, text: "\(isRedo ? "Redone" : "Undone"): \(step.words)", spot: spot,
            steps: model.history.steps, pickedId: model.selectedId)
    }

    func endStepNotice() {
        lastStep?.isOver = true
    }
}
