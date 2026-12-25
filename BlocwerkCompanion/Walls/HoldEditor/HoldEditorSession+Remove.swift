import Foundation

/// Removing a hold: one that boulders use is asked about first.
extension HoldEditorSession {
    /// The hold the question is about, while it is there.
    var removal: EditedHold? {
        removalId.flatMap { id in model.holds.first { $0.id == id } }
    }

    /// A hold no current boulder uses is removed at once; one whose boulders are not known counts as used. A linked copy's
    /// boulders do not count: they stay as they are.
    func askToRemove(_ id: UUID) {
        guard let hold = model.holds.first(where: { $0.id == id }) else {
            return
        }
        if hold.copyBoulders(in: model.uses)?.allSatisfy(\.isHistoric) == true {
            model.delete(id)
            return
        }
        // The Remove tool picks no hold: this one is picked so that the reader sees which hold is meant.
        if tool == .remove {
            model.selectedId = id
        }
        removalId = id
    }

    /// `asked` is the hold the dialog was shown for: SwiftUI may close the dialog, which counts as a cancel, before its
    /// button acts.
    func confirmRemoval(_ asked: UUID? = nil) {
        guard let id = asked ?? removalId else {
            return
        }
        removalId = nil
        model.delete(id)
    }

    func cancelRemoval() {
        guard removalId != nil else {
            return
        }
        removalId = nil
        if tool == .remove {
            model.selectedId = nil
        }
    }

    /// A merge or split begins here, so that no question is left open over it.
    func beginJoinOrCut(_ start: (HoldToolsModel) -> Void) {
        cancelRemoval()
        cancelDirectionPick()
        endStepNotice()
        tools.map(start)
    }
}
