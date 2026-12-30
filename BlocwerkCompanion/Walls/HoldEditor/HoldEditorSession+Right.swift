import Foundation

/// "Is this a hold with the right outline?": the holds nobody vouched for, answered one after the other, in the
/// instance's order, the unsure ones first.
extension HoldEditorSession {
    /// Asked about a hold the instance has as it shows: one changed here is checked by saving it.
    func asksIfRight(_ hold: EditedHold) -> Bool {
        offersRight && !hold.isNew && !unsaved.contains(hold.id) && labels?.unchecked.contains(hold.id) == true
    }

    /// "Not sure after all", on a hold said to be right from here.
    func offersTakeBack(_ hold: EditedHold) -> Bool {
        offersRight && labels?.saidRight.contains(hold.id) == true && labels?.unchecked.contains(hold.id) == false
    }

    func answerRight(_ id: UUID, _ right: Bool, at now: TimeInterval = ProcessInfo.processInfo.systemUptime) async {
        var isPressed = false
        pressCard(id, at: now) { isPressed = true }
        guard isPressed, !isLocked, let labels else {
            return
        }
        let before = labels.unchecked
        isSayingRight = true
        defer { isSayingRight = false }
        do {
            try await labels.sayRight(id, right)
        } catch is CancellationError {
            return
        } catch {
            model.failure = TrainingText.message(for: error)
            return
        }
        // The instance undoes no earlier cut or join after a save.
        tools?.last = nil
        highlight.note(id, isAnswered: right)
        if right {
            goOn(from: id, in: before)
        } else if model.selectedId == id {
            // "Right" comes back where "Not sure after all" was: a second tap is not meant for it.
            arrival = (id, ProcessInfo.processInfo.systemUptime)
        }
    }

    /// The unchecked hold after the answered one comes by itself, unless another was picked meanwhile.
    private func goOn(from id: UUID, in before: [UUID]) {
        guard model.selectedId == id, let left = labels?.unchecked else {
            return
        }
        let after = before.drop { $0 != id }.dropFirst()
        guard let next = after.first(where: left.contains) ?? left.first else {
            model.selectedId = nil
            model.notice = TrainingText.allChecked
            return
        }
        model.selectedId = next
        highlight.arrive(at: next, in: walkHolds)
        arrival = (next, ProcessInfo.processInfo.systemUptime)
    }
}
