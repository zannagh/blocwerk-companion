import Foundation

/// The signed-in reader's id, for the rules that name a person (update mode's admin).
extension AuthStore {
    var readerId: UUID? {
        if case .signedIn(let account?) = state {
            return account.id
        }
        return nil
    }

    /// Whose queued writes this iPhone may send; also known offline, by the key.
    var markReader: MarkReader {
        MarkReader(accountId: readerId, keyTag: key.map(MarkReader.tag(of:)))
    }

    /// Whose queued writes a sign-out of `instance` deletes. An instance that is not active has only its stored key, which
    /// may ask for Face ID: read only when something waits. A read that fails throws: whose the writes are is not known then.
    func markReader(on instance: URL) async throws -> MarkReader {
        guard instance != self.instance, !MarkQueues.waiting(for: instance).isEmpty else {
            return instance == self.instance ? markReader : MarkReader()
        }
        return MarkReader(keyTag: try await storedKey(for: instance).map(MarkReader.tag(of:)))
    }

    /// Whose panel photos this iPhone may show; also known offline, by the key.
    var panelPhotoOwner: PanelPhotoOwner {
        PanelPhotoOwner(accountId: readerId, key: key)
    }
}
