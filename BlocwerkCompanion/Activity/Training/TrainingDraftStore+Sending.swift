import Foundation

/// What the instance knows of the sessions kept here.
extension TrainingDraftStore {
    func savedId(_ key: UUID, instance: String) -> UUID? {
        all(instance: instance).first { $0.id == key }?.savedId
    }

    /// The instance has the session up to `revision`: the draft goes, unless it changed since or was discarded.
    func settle(_ key: UUID, revision: Int, savedId: UUID, instance: String) {
        var drafts = all(instance: instance)
        guard let index = drafts.firstIndex(where: { $0.id == key }), drafts[index].isUnsent else {
            return
        }
        if (drafts[index].revision ?? 1) <= revision {
            drafts.remove(at: index)
        } else {
            drafts[index].savedId = savedId
        }
        write(drafts, instance: instance)
    }

    /// The session was discarded: its sets go, and the instance is still to be told.
    func throwAway(_ key: UUID, kind: TrainingKind, instance: String, reader: MarkReader) {
        var stored = StoredTrainingDraft(id: key, kind: kind, payload: Data(), savedAt: .now)
        stored.setOwner(reader)
        stored.thrownAway = true
        write(all(instance: instance).filter { $0.id != key } + [stored], instance: instance)
    }

    func thrownAway(_ kind: TrainingKind, instance: String, reader: MarkReader) -> [UUID] {
        all(instance: instance).filter { $0.kind == kind && !$0.isUnsent && reader.owns($0) }.map(\.id)
    }
}
