import Foundation
import Observation

/// A training photo's labels while they are edited, as the web's label editor: holds picked, moved, added, recoloured
/// and deleted, then saved together against the stamp the draft was read at; the areas and the whole-image statement
/// beside them (`TrainingLabelModel+Areas`). A save from another page meanwhile is not overwritten: the editor says so
/// and offers the newest labels.
@MainActor
@Observable
final class TrainingLabelModel {
    let projectId: UUID
    let service: any WallTrainingService
    private(set) var draft: TrainingDraft?
    private(set) var original: [UUID: TrainingLabelHold] = [:]
    private(set) var holds: [TrainingLabelHold] = []
    private(set) var deleted: [UUID] = []
    /// The stamp the next save goes against; it moves with each save of holds or areas.
    private(set) var stamp = 0
    var selectedId: UUID?
    var isAdding = false
    /// A save of holds or areas is under way: nothing is edited meanwhile, so no edit is lost when it is read back.
    var isSaving = false
    /// The labels were saved meanwhile from another page: only "Load the newest labels" goes on.
    private(set) var isStale = false
    var notice: String?
    var failure: String?

    // The areas (see TrainingLabelModel+Areas).
    var areas: [TrainingLabelArea] = []
    var wholeImageChecked = false
    var areasChanged = false
    var drawKind: TrainingAreaKind = .ignore
    var drawReason: TrainingIgnoreReason = .person

    init(projectId: UUID, service: any WallTrainingService) {
        self.projectId = projectId
        self.service = service
    }

    var editable: Bool {
        draft?.editable == true && !isStale
    }

    /// Edits are taken: editable, and no save under way.
    var mayEdit: Bool {
        editable && !isSaving
    }

    /// Unsaved holds or areas: leaving asks first.
    var hasUnsaved: Bool {
        hasChanges || areasChanged
    }

    /// No editor to offer (an instance without the app's labelling routes, the labels cannot be read) or the holds are
    /// still being detected: the page shows the photo and the web's editor instead.
    var showsFallback: Bool {
        guard let draft else {
            return failure != nil
        }
        return draft.isDetecting
    }

    var selected: TrainingLabelHold? {
        holds.first { $0.id == selectedId }
    }

    var changes: TrainingDraftSave {
        TrainingDraftSave(
            stamp: stamp,
            added: holds.filter { original[$0.id] == nil },
            updated: holds.filter { hold in original[hold.id].map { $0 != hold } ?? false },
            deleted: deleted)
    }

    var hasChanges: Bool {
        !changes.isEmpty
    }

    /// Reads the labels; unsaved changes are dropped, except drawn areas when `keepingAreas` (a save of holds).
    func load(keepingAreas: Bool = false) async {
        do {
            take(try await service.draft(projectId), keepingAreas: keepingAreas)
            failure = nil
        } catch is CancellationError {
            return
        } catch {
            failure = TrainingText.message(for: error)
        }
    }

    func add(x: Double, y: Double) {
        guard mayEdit else {
            return
        }
        let hold = TrainingLabelHold.added(x: x, y: y)
        holds.append(hold)
        selectedId = hold.id
        isAdding = false
    }

    /// The hold under a spot: the smallest that contains it.
    func hold(atX x: Double, y: Double) -> TrainingLabelHold? {
        holds.filter { $0.contains(x: x, y: y) }.min { $0.radius < $1.radius }
    }

    func change(_ id: UUID, _ edit: (inout TrainingLabelHold) -> Void) {
        guard mayEdit, let index = holds.firstIndex(where: { $0.id == id }) else {
            return
        }
        edit(&holds[index])
    }

    func delete(_ id: UUID) {
        guard mayEdit else {
            return
        }
        holds.removeAll { $0.id == id }
        if original[id] != nil {
            deleted.append(id)
        }
        selectedId = nil
    }

    func discard() {
        holds = draft?.holds ?? []
        deleted = []
        selectedId = nil
    }

    /// Picks the next (or previous) hold not checked yet, after the picked one, as "Next not checked".
    func step(_ direction: Int) {
        let open = (draft?.unchecked ?? []).filter { id in holds.contains { $0.id == id } }
        guard !open.isEmpty else {
            notice = "Every hold is checked."
            return
        }
        let at = selectedId.flatMap { open.firstIndex(of: $0) }
        let next = at.map { ($0 + direction + open.count) % open.count } ?? (direction > 0 ? 0 : open.count - 1)
        selectedId = open[next]
    }

    func save() async {
        let save = changes
        guard !save.isEmpty, !isSaving else {
            return
        }
        isSaving = true
        defer { isSaving = false }
        do {
            stamp = try await service.saveDraft(projectId, save).stamp
            // Drawn areas not saved yet stay: only the holds were sent.
            await load(keepingAreas: areasChanged)
            notice = save.count == 1 ? "1 change saved." : "\(save.count) changes saved."
        } catch {
            fail(error)
        }
    }

    func detectAgain() async {
        do {
            try await service.detectAgain(projectId)
            await load()
        } catch {
            fail(error)
        }
    }

    /// A refusal; the instance's 409 for labels saved meanwhile stops editing until the newest labels are read.
    func fail(_ error: any Error) {
        let message = TrainingText.message(for: error)
        isStale = message.hasPrefix("The labels were saved meanwhile")
        failure = message
    }

    private func take(_ next: TrainingDraft, keepingAreas: Bool = false) {
        draft = next
        stamp = next.stamp
        holds = next.holds
        original = Dictionary(uniqueKeysWithValues: next.holds.map { ($0.id, $0) })
        deleted = []
        if !keepingAreas {
            areas = next.areas
            wholeImageChecked = next.wholeImageChecked
            areasChanged = false
        }
        isStale = false
        if let selectedId, !holds.contains(where: { $0.id == selectedId }) {
            self.selectedId = nil
        }
    }
}
