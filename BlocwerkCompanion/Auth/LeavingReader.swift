import Foundation

/// Who signs out: what only this iPhone has of theirs is deleted, anybody else's stays.
struct LeavingReader: Hashable, Sendable {
    var marks = MarkReader()
    /// Nil when nobody is known: then no photos are deleted.
    var photos: PanelPhotoOwner?

    init() {}

    init(accountId: UUID? = nil, key: String?) {
        marks = MarkReader(accountId: accountId, keyTag: key.map(MarkReader.tag(of:)))
        photos = key.map { PanelPhotoOwner(accountId: accountId, key: $0) }
    }
}
