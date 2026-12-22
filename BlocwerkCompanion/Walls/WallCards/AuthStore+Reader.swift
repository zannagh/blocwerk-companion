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

    /// Whose panel photos this iPhone may show; also known offline, by the key.
    var panelPhotoOwner: PanelPhotoOwner {
        PanelPhotoOwner(accountId: readerId, key: key)
    }
}
