import Foundation

/// The areas of a training photo, as the web's area editor: a box drawn as a volume, a part to ignore (with why) or a
/// checked part; "Checked again" for a checked area a later hold edit fell into; the whole-image statement; then Save.
extension TrainingLabelModel {
    /// A box from two corners, as the drawn kind (and reason for an ignore area). A box too small to mean anything is
    /// left out.
    func addArea(from a: TrainingAreaPoint, to b: TrainingAreaPoint) {
        guard mayEdit, abs(a.x - b.x) > 0.005, abs(a.y - b.y) > 0.005 else {
            return
        }
        areas.append(.box(drawKind, reason: drawReason, from: a, to: b))
        areasChanged = true
    }

    func removeArea(_ id: UUID) {
        guard mayEdit else {
            return
        }
        areas.removeAll { $0.id == id }
        areasChanged = true
    }

    func recheckArea(_ id: UUID) {
        guard mayEdit, let index = areas.firstIndex(where: { $0.id == id }) else {
            return
        }
        areas[index].needsCheck = false
        areasChanged = true
    }

    func setWholeImageChecked(_ checked: Bool) {
        guard mayEdit else {
            return
        }
        wholeImageChecked = checked
        areasChanged = true
    }

    /// Saves the areas and the statement; hold changes have to be saved or undone first, as on the web.
    func saveAreas() async {
        guard areasChanged, !isSaving else {
            return
        }
        guard !hasChanges else {
            failure = "Save or undo the hold changes first."
            return
        }
        isSaving = true
        defer { isSaving = false }
        do {
            _ = try await service.saveAreas(projectId, TrainingAreasSave(stamp: stamp, areas: areas, wholeImageChecked: wholeImageChecked))
            await load()
            notice = "Areas saved."
        } catch {
            fail(error)
        }
    }

    /// Confirm's answer, after the page was read again: "Version N confirmed." or the refusal.
    func showConfirmAnswer(_ message: String?, taken: Bool) {
        guard let message else {
            return
        }
        if taken {
            notice = message
            failure = nil
        } else {
            failure = message
        }
    }

    /// Why Confirm cannot start now: unsaved holds or areas, as the web says it; nil when it may.
    var confirmBlocked: String? {
        if hasChanges {
            return "Save or undo the hold changes first."
        }
        return areasChanged ? "Save or remove the drawn areas first." : nil
    }
}
