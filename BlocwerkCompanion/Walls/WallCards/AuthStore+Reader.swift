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

    /// Whose unsent writes, sessions, uploads and panel photos a sign-out of `instance` deletes. An instance that is not
    /// active has only its stored key, which may ask for Face ID: read only when something waits (`uploadsWait`: the app
    /// knows of uploads). A read that fails throws: whose they are is not known then.
    func leavingReader(on instance: URL, uploadsWait: Bool = false) async throws -> LeavingReader {
        guard instance != self.instance else {
            return leavingReader
        }
        let partition = WallCaches.partition(for: instance)
        TrainingDraftStore().dropEnded(instance: partition)
        let somethingWaits = uploadsWait || !PanelPhotoStore.drafts(partition: partition).isEmpty
            || !TrainingDraftStore().all(instance: partition).isEmpty || !MarkQueues.waiting(for: instance).isEmpty
        guard somethingWaits else {
            return LeavingReader()
        }
        return LeavingReader(key: try await storedKey(for: instance))
    }

    /// Whose panel photos this iPhone may show; also known offline, by the key.
    var panelPhotoOwner: PanelPhotoOwner {
        PanelPhotoOwner(accountId: readerId, key: key)
    }
}
