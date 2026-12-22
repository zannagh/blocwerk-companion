import Foundation

/// Whose the queued writes are.
extension MarkQueue {
    /// The reader's own writes; those of another account stay on this iPhone but are nobody else's to see.
    var own: [QueuedMark] {
        entries.filter(isOwn)
    }

    /// Made under an earlier sign-in the instance never named: the reader says whether they are theirs.
    var unclear: [QueuedMark] {
        entries.filter { reader.ownership(of: $0) == .unclear }
    }

    func isOwn(_ mark: QueuedMark) -> Bool {
        reader.ownership(of: mark) == .mine
    }

    /// "Send as mine": they go like any other write of the reader's.
    func claimUnclear() {
        for index in entries.indices where reader.ownership(of: entries[index]) == .unclear {
            entries[index].ownerId = reader.accountId
            entries[index].ownerTag = reader.keyTag
        }
        save()
        flush()
    }

    func deleteUnclear() {
        entries.removeAll { reader.ownership(of: $0) == .unclear }
        save()
    }

    /// Once the account is known, its writes carry both the account and the key in use: the account outlives this key,
    /// and the key is known without a signal.
    func nameOwnWrites() {
        guard let account = reader.accountId else {
            return
        }
        var changed = false
        for index in entries.indices where isOwn(entries[index]) {
            if entries[index].ownerId != account || entries[index].ownerTag != reader.keyTag {
                entries[index].ownerId = account
                entries[index].ownerTag = reader.keyTag
                changed = true
            }
        }
        if changed {
            save()
        }
    }

    /// See `MarkQueueFile.nameOldWrites`.
    func nameOldWrites(_ keyTag: String) {
        var stored = MarkQueueFile(entries: entries)
        if stored.nameOldWrites(keyTag) {
            entries = stored.entries
            save()
        }
    }
}
