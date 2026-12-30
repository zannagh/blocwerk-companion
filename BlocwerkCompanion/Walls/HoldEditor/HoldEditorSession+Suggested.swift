import Foundation

/// "Suggested colours" goes on by itself: once the walk's hold is answered, the next one comes.
extension HoldEditorSession {
    /// How long after such a step the card does nothing: a second tap may still be meant for the hold before.
    static let unseenTime: TimeInterval = 0.4

    var isSuggesting: Bool {
        isHighlighting && highlight.key == .suggested
    }

    /// The holds whose colour is still proposed: it changes with every answer, and with undo.
    var proposedHolds: Set<UUID> {
        Set(model.holds.filter(\.colorStillProposed).map(\.id))
    }

    /// A finger still drags, or the holds are being saved, cut or joined: the walk waits.
    var isEditUnderWay: Bool {
        model.history.isOpen || model.isSaving || isSayingRight || isToolBusy
    }

    /// The walk's answered holds that are still there.
    var answeredHolds: [EditedHold] {
        model.holds.filter { highlight.answered.contains($0.id) }
    }

    func canStep(_ way: Int) -> Bool {
        !walkHolds.isEmpty || (way < 0 && !answeredHolds.isEmpty)
    }

    /// To be asked after every change; true when the walk went on. Only with Select in the hand: another tool, or a merge
    /// that can still be undone, keeps what it has. A hold somebody else removed was not answered: the walk stays, so that
    /// the notice about it can be read.
    func goOn(at now: TimeInterval = ProcessInfo.processInfo.systemUptime) -> Bool {
        guard highlight.key == .suggested, !isEditUnderWay, highlight.settle(model.holds, walk: walkHolds) else {
            return false
        }
        guard tool == .select, tools?.showsPanel != true, !model.selectionGone, !walkHolds.isEmpty else {
            return false
        }
        walk(1)
        arrival = model.selectedId.map { ($0, now) }
        return true
    }

    /// A press on the card of the hold `id`. It does nothing once another hold is picked, nor right after the walk brought
    /// this one by itself: it has not been seen yet.
    func pressCard(_ id: UUID, at now: TimeInterval = ProcessInfo.processInfo.systemUptime, _ act: () -> Void) {
        let isUnseen = arrival.map { $0.id == id && now - $0.time < Self.unseenTime } ?? false
        if model.selectedId == id, !isUnseen {
            act()
        }
    }

    /// "Keep", or a colour from the card's menu.
    func answerColour(_ id: UUID, _ color: String?, at now: TimeInterval = ProcessInfo.processInfo.systemUptime) {
        pressCard(id, at: now) { paintHold(id, color) }
    }
}
