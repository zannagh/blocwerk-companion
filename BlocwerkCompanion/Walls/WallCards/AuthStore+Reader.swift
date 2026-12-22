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

    /// Who a sign-out of the active instance signs out.
    var leavingReader: LeavingReader {
        LeavingReader(accountId: readerId, key: key)
    }

    /// Whose queued writes and panel photos a sign-out of `instance` deletes. An instance that is not active has only its stored key, which
    /// may ask for Face ID: read only when something waits. A read that fails throws: whose they are is not known then.
    func leavingReader(on instance: URL) async throws -> LeavingReader {
        guard instance != self.instance else {
            return leavingReader
        }
        let hasPhotos = !PanelPhotoStore.drafts(partition: WallCaches.partition(for: instance)).isEmpty
        guard hasPhotos || !MarkQueues.waiting(for: instance).isEmpty else {
            return LeavingReader()
        }
        return LeavingReader(key: try await storedKey(for: instance))
    }

    /// Whose panel photos this iPhone may show; also known offline, by the key.
    var panelPhotoOwner: PanelPhotoOwner {
        PanelPhotoOwner(accountId: readerId, key: key)
    }
}
