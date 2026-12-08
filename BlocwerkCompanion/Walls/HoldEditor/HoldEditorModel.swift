import Foundation
import Observation

/// One panel's holds while they are edited, and saving them as one batch. Added holds carry their own id as clientId,
/// so resending a batch whose answer was lost adds nothing twice; after a save that stopped part way, what was saved is
/// taken in and only the rest is sent again.
@MainActor
@Observable
final class HoldEditorModel {
    let panelId: UUID
    private let source: PanelHoldSource
    /// The saved holds as the instance has them.
    private(set) var original: [UUID: EditedHold] = [:]
    private(set) var holds: [EditedHold] = []
    private(set) var deleted: [UUID] = []
    private(set) var marked: [UUID] = []
    var selectedId: UUID? {
        didSet {
            if selectedId != nil {
                selectionGone = false
            }
        }
    }
    /// The picked hold is no longer on the panel after it was read again (deleted or merged elsewhere meanwhile).
    private(set) var selectionGone = false
    private(set) var isLoaded = false
    private(set) var isSaving = false
    var failure: String?
    var notice: String?

    init(panelId: UUID, source: PanelHoldSource) {
        self.panelId = panelId
        self.source = source
    }

    var selected: EditedHold? {
        holds.first { $0.id == selectedId }
    }

    var batch: PanelHoldBatch {
        PanelHoldBatch(
            added: holds.filter(\.isNew).map(\.asAdd),
            updated: holds.compactMap { hold in
                guard !hold.isNew, let read = original[hold.id], read != hold else {
                    return nil
                }
                let update = hold.update(from: read)
                return update.isEmpty ? nil : update
            },
            markedChanged: marked, deleted: deleted)
    }

    var hasChanges: Bool {
        !batch.isEmpty
    }

    func load() async {
        do {
            take(try await source.load(panelId))
            isLoaded = true
            failure = nil
        } catch is CancellationError {
            return
        } catch {
            failure = HoldEditorText.message(for: error)
        }
    }

    /// A new circle at the spot, selected.
    func add(x: Double, y: Double) {
        let hold = EditedHold(x: min(max(x, 0), 1), y: min(max(y, 0), 1))
        holds.append(hold)
        selectedId = hold.id
    }

    /// The hold under a spot: the smallest that contains it.
    func hold(atX x: Double, y: Double) -> EditedHold? {
        holds.filter { $0.contains(x: x, y: y) }.min { $0.radius < $1.radius }
    }

    func change(_ id: UUID, _ edit: (inout EditedHold) -> Void) {
        guard let index = holds.firstIndex(where: { $0.id == id }) else {
            return
        }
        edit(&holds[index])
    }

    func delete(_ id: UUID) {
        guard let hold = holds.first(where: { $0.id == id }) else {
            return
        }
        holds.removeAll { $0.id == id }
        marked.removeAll { $0 == id }
        if !hold.isNew {
            deleted.append(id)
        }
        selectedId = nil
    }

    /// "Mark as changed": the hold's boulders are flagged for review when saved.
    func toggleMarked(_ id: UUID) {
        if marked.contains(id) {
            marked.removeAll { $0 == id }
        } else if original[id] != nil {
            marked.append(id)
        }
    }

    func discard() {
        holds = original.values.sorted { ($0.y, $0.x) < ($1.y, $1.x) }
        deleted = []
        marked = []
        selectedId = nil
    }

    func save() async {
        let batch = batch
        guard !batch.isEmpty, !isSaving else {
            return
        }
        isSaving = true
        defer { isSaving = false }
        do {
            switch try await source.save(panelId, batch) {
            case .saved(let saved):
                takeSaved(saved)
                notice = HoldEditorText.saved(retired: saved.retired)
                failure = nil
            case .stopped(let stopped):
                takeProgress(stopped.saved)
                await takeKept(stopped.saved)
                failure = stopped.message
                takeStale(stopped)
            }
        } catch {
            failure = HoldEditorText.message(for: error)
        }
    }

    private func take(_ loaded: [PanelHold]) {
        let edited = loaded.filter { !$0.isVirtual }.map(EditedHold.init)
        original = Dictionary(uniqueKeysWithValues: edited.map { ($0.id, $0) })
        holds = edited
        deleted = []
        marked = []
        dropGoneSelection()
    }

    /// The instance's holds after the save; a source that sends none (the fixtures) keeps the edited ones as saved.
    private func takeSaved(_ saved: PanelHoldSaved) {
        guard saved.holds.isEmpty else {
            // A hold added and picked keeps being picked under the id the instance gave it.
            if let picked = selectedId, let id = PanelHoldProgress(savedIds: saved.savedIds).savedId(of: picked) {
                selectedId = id
            }
            take(saved.holds)
            return
        }
        takeProgress(PanelHoldProgress(
            savedIds: saved.savedIds, updated: holds.filter { !$0.isNew }.map(\.id), markedChanged: marked, deleted: deleted))
    }

    /// What a stopped save wrote stays written: added holds take their saved ids, written states become the saved ones.
    private func takeProgress(_ progress: PanelHoldProgress) {
        holds = holds.map { hold in
            guard hold.isNew, let id = progress.savedId(of: hold.id) else {
                return hold
            }
            original[id] = hold.saved(as: id)
            if selectedId == hold.id {
                selectedId = id
            }
            return hold.saved(as: id)
        }
        for id in progress.updated {
            original[id] = holds.first { $0.id == id }
        }
        marked.removeAll { progress.markedChanged.contains($0) }
        let gone = Set(progress.deleted + progress.alreadyGone)
        deleted.removeAll { gone.contains($0) }
        for id in gone {
            original[id] = nil
        }
    }

    /// After a stopped save, what the instance kept: the panel is read again, a written hold takes its stored state,
    /// an edit not written yet stays on top of it (and is sent again), and a hold gone there leaves. Without an answer
    /// the edited states stand in.
    private func takeKept(_ progress: PanelHoldProgress) async {
        guard let fresh = try? await source.load(panelId) else {
            return
        }
        let stored = fresh.filter { !$0.isVirtual }.map(EditedHold.init)
        let kept = Dictionary(uniqueKeysWithValues: stored.map { ($0.id, $0) })
        let written = Set(progress.updated + Array(progress.savedIds.values))
        var merged: [EditedHold] = holds.compactMap { hold in
            if hold.isNew {
                return hold
            }
            guard let server = kept[hold.id] else {
                return nil
            }
            return written.contains(hold.id) || original[hold.id] == hold ? server : hold
        }
        let known = Set(merged.map(\.id)).union(deleted)
        merged += stored.filter { !known.contains($0.id) }
        original = kept
        holds = merged
        deleted.removeAll { kept[$0] == nil }
        marked.removeAll { kept[$0] == nil }
        dropGoneSelection()
    }

    /// A picked hold the panel no longer has is unpicked, and the editor says why.
    private func dropGoneSelection() {
        if let selectedId, !holds.contains(where: { $0.id == selectedId }) {
            self.selectedId = nil
            selectionGone = true
        }
    }

    /// Holds someone changed meanwhile (a 409): they take their state now, the reader's edits on them are dropped (and
    /// said so), and every other edit stays to be saved again.
    private func takeStale(_ stopped: PanelHoldStopped) {
        let stale = Set(stopped.saved.stale ?? [])
        guard !stale.isEmpty else {
            return
        }
        for hold in (stopped.current ?? []).filter({ stale.contains($0.id) }) {
            let now = EditedHold(hold)
            original[hold.id] = now
            if let index = holds.firstIndex(where: { $0.id == hold.id }) {
                holds[index] = now
            } else {
                holds.append(now)
            }
        }
        marked.removeAll { stale.contains($0) }
        failure = HoldEditorText.stale(stale.count)
    }
}
