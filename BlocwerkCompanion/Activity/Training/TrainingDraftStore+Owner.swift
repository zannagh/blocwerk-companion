import Foundation

/// Whose the unsaved sessions are.
extension TrainingDraftStore {
    /// `reader` is signed in: their sessions carry both the account and the key in use from now on.
    func signIn(_ reader: MarkReader, instance: String) {
        guard reader.accountId != nil else {
            return
        }
        setOwner(reader, instance: instance) {
            reader.owns($0) && ($0.ownerId != reader.accountId || $0.ownerTag != reader.keyTag)
        }
    }

    /// `reader` signed out: their sessions go, all others stay.
    func signOut(_ reader: MarkReader, instance: String) {
        remove(instance: instance) { reader.owns($0) }
    }

    func unsentCount(instance: String, reader: MarkReader) -> Int {
        all(instance: instance).count { $0.isUnsent && reader.owns($0) }
    }

    /// Sessions the app cannot tell the owner of: from an older version, or from a sign-in the instance never named.
    func unclear(instance: String, reader: MarkReader) -> [StoredTrainingDraft] {
        all(instance: instance).filter { $0.isUnsent && isUnclear($0, reader) }
    }

    func claimUnclear(instance: String, reader: MarkReader) {
        setOwner(reader, instance: instance) { isUnclear($0, reader) }
    }

    func deleteUnclear(instance: String, reader: MarkReader) {
        remove(instance: instance) { isUnclear($0, reader) }
    }

    private func isUnclear(_ draft: StoredTrainingDraft, _ reader: MarkReader) -> Bool {
        reader.isKnown && reader.ownership(of: draft) == .unclear
    }

    private func setOwner(_ reader: MarkReader, instance: String, where matches: (StoredTrainingDraft) -> Bool) {
        var drafts = all(instance: instance)
        let found = drafts.indices.filter { matches(drafts[$0]) }
        guard !found.isEmpty else {
            return
        }
        for index in found {
            drafts[index].setOwner(reader)
        }
        write(drafts, instance: instance)
    }
}
