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
                failure = stopped.message
                await takeKept(stopped)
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

    /// After a stopped save, what the instance has now: the panel read again, and for holds someone changed meanwhile
    /// (a 409) their state as the answer gives it. A written hold takes its stored state; an edit not written yet is put
    /// on top of the stored state (only the fields the reader changed, on the new revision, so nobody's change is sent
    /// back over); a hold gone there leaves. A hold the instance did not say anything about keeps the edit on the state
    /// (and revision) it was made on, so the next save is refused again rather than overwriting.
    private func takeKept(_ stopped: PanelHoldStopped) async {
        let progress = stopped.saved
        let fresh = try? await source.load(panelId)
        var server: [UUID: EditedHold] = [:]
        for hold in (fresh ?? []).filter({ !$0.isVirtual }) + (stopped.current ?? []) {
            server[hold.id] = EditedHold(hold)
        }
        let written = Set(progress.updated + Array(progress.savedIds.values))
        var clashes = 0
        var merged: [EditedHold] = holds.compactMap { hold in
            guard !hold.isNew else {
                return hold
            }
            guard let now = server[hold.id] else {
                return fresh == nil ? hold : nil
            }
            guard !written.contains(hold.id), let base = original[hold.id], base != hold else {
                return now
            }
            let (replayed, clashed) = hold.replayed(from: base, onto: now)
            clashes += clashed ? 1 : 0
            return replayed
        }
        if let fresh {
            let known = Set(merged.map(\.id)).union(deleted)
            merged += fresh.filter { !$0.isVirtual && !known.contains($0.id) }.map(EditedHold.init)
            original = original.filter { server[$0.key] != nil }
            deleted.removeAll { server[$0] == nil }
            marked.removeAll { server[$0] == nil }
        }
        original.merge(server) { _, now in now }
        holds = merged
        dropGoneSelection()
        let stale = progress.stale ?? []
        if !stale.isEmpty || clashes > 0 {
            let meanwhile = HoldEditorText.changedMeanwhile(stale: stale.count, clashes: clashes)
            // A 409's own message says what this one says; after another stop, why it stopped stays first.
            failure = stale.isEmpty ? [failure, meanwhile].compactMap(\.self).joined(separator: " ") : meanwhile
        }
    }

    /// A picked hold the panel no longer has is unpicked, and the editor says why.
    private func dropGoneSelection() {
        if let selectedId, !holds.contains(where: { $0.id == selectedId }) {
            self.selectedId = nil
            selectionGone = true
        }
    }
}
