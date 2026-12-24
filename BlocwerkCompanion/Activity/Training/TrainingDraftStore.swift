import Foundation

/// Training sessions that were logged but not saved, kept on this iPhone per instance with the person who logged them, so
/// a refused or interrupted save (a 401 signs the app out) does not lose the sets. The screen offers its owner theirs
/// again when it opens.
struct TrainingDraftStore: @unchecked Sendable {
    var defaults = UserDefaults.standard

    /// Everybody's unsaved sessions on an instance, the oldest first.
    func all(instance: String) -> [StoredTrainingDraft] {
        let stored = defaults.data(forKey: key(instance))
            .flatMap { try? JSONDecoder().decode([StoredTrainingDraft].self, from: $0) }
        return TrainingKind.allCases.compactMap { old($0, instance) } + (stored ?? [])
    }

    /// `savedId`: the session on the instance, when an earlier state of it was saved there.
    func save<Draft: SessionDraft>(_ draft: Draft, instance: String, reader: MarkReader, savedId: UUID? = nil) {
        guard let payload = try? JSONEncoder().encode(draft) else {
            return
        }
        var stored = StoredTrainingDraft(id: draft.clientRequestId, kind: Draft.kind, payload: payload, savedAt: .now)
        stored.setOwner(reader)
        stored.revision = draft.revision
        stored.savedId = savedId ?? self.savedId(draft.clientRequestId, instance: instance)
        write(all(instance: instance).filter { $0.id != stored.id } + [stored], instance: instance)
    }

    /// The reader's newest session that is unsaved, or saved, not finished and still going on at `time`.
    func load<Draft: SessionDraft>(
        _ type: Draft.Type, instance: String, reader: MarkReader, at time: Date = .now
    ) -> Draft? {
        all(instance: instance).reversed().lazy
            .filter { $0.kind == Draft.kind && $0.thrownAway != true && reader.owns($0) }
            .compactMap { stored in
                let draft = try? JSONDecoder().decode(Draft.self, from: stored.payload)
                return stored.isUnsent || draft?.goesOn(at: time) == true ? draft : nil
            }
            .first
    }

    func hasDraft(kind: TrainingKind, instance: String, reader: MarkReader) -> Bool {
        all(instance: instance).contains { $0.kind == kind && $0.isUnsent && reader.owns($0) }
    }

    /// The session was saved, or thrown away.
    func clear(_ id: UUID, instance: String) {
        remove(instance: instance) { $0.id == id }
    }

    func remove(instance: String, where matches: (StoredTrainingDraft) -> Bool) {
        let drafts = all(instance: instance)
        let left = drafts.filter { !matches($0) }
        if left.count != drafts.count {
            write(left, instance: instance)
        }
    }

    /// `all` holds the older versions' sessions too, so writing moves them into the list.
    func write(_ drafts: [StoredTrainingDraft], instance: String) {
        guard let data = try? JSONEncoder().encode(drafts) else {
            return
        }
        defaults.set(data, forKey: key(instance))
        for kind in TrainingKind.allCases where old(kind, instance) != nil {
            defaults.removeObject(forKey: oldKey(kind, instance))
        }
    }

    /// Older versions kept one session per kind, with no owner.
    private func old(_ kind: TrainingKind, _ instance: String) -> StoredTrainingDraft? {
        guard let payload = defaults.data(forKey: oldKey(kind, instance)) else {
            return nil
        }
        let decoder = JSONDecoder()
        let id: UUID? = switch kind {
        case .hangboard: (try? decoder.decode(HangboardDraft.self, from: payload))?.clientRequestId
        case .pullups: (try? decoder.decode(PullupDraft.self, from: payload))?.clientRequestId
        }
        return id.map { StoredTrainingDraft(id: $0, kind: kind, payload: payload) }
    }

    private func key(_ instance: String) -> String {
        "trainingDrafts.\(instance)"
    }

    private func oldKey(_ kind: TrainingKind, _ instance: String) -> String {
        "trainingDraft.\(instance).\(kind.rawValue)"
    }
}
