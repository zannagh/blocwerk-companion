import Foundation

/// What the instance knows of the sessions kept here.
extension TrainingDraftStore {
    /// The reader's unsaved sessions of a kind that are not on the screen, the oldest first.
    func waiting<Draft: SessionDraft>(_ type: Draft.Type, except key: UUID, instance: String, reader: MarkReader) -> [Draft] {
        all(instance: instance)
            .filter { $0.kind == Draft.kind && $0.isUnsent && $0.id != key && reader.owns($0) }
            .compactMap { try? JSONDecoder().decode(Draft.self, from: $0.payload) }
    }

    func savedId(_ key: UUID, instance: String) -> UUID? {
        all(instance: instance).first { $0.id == key }?.savedId
    }

    func has(_ key: UUID, instance: String) -> Bool {
        all(instance: instance).contains { $0.id == key && $0.isUnsent }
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
