import Foundation

/// Sessions the instance refused for good: they stay here until the reader sends them again or discards them.
extension TrainingDraftStore {
    /// `revision` was refused; a session that changed since is sent again by itself, unless it is gone.
    func refuse(_ key: UUID, revision: Int, _ refusal: TrainingRefusal, instance: String) {
        var drafts = all(instance: instance)
        guard let index = drafts.firstIndex(where: { $0.id == key }), drafts[index].isUnsent,
              refusal.isGone || (drafts[index].revision ?? 1) <= revision
        else {
            return
        }
        drafts[index].refused = refusal.reason
        drafts[index].gone = refusal.isGone ? true : nil
        write(drafts, instance: instance)
    }

    func refusal(_ key: UUID, instance: String) -> TrainingRefusal? {
        all(instance: instance).first { $0.id == key && $0.isUnsent }?.refusal
    }

    /// The reader's refused sessions, the oldest first.
    func refused(instance: String, reader: MarkReader) -> [StoredTrainingDraft] {
        all(instance: instance).filter { $0.isUnsent && $0.refused != nil && reader.owns($0) }
    }
}
