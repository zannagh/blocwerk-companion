import Foundation

/// Something kept on this iPhone until it is sent, with the person who made it.
protocol OwnedByReader {
    /// The account that made it; only that account sends it. Nil while the instance had not said who is signed in.
    var ownerId: UUID? { get set }
    /// The fingerprint of the key it was made under (`MarkReader.tag`), never the key. Nil from older builds: without
    /// an account too, the reader is asked.
    var ownerTag: String? { get set }
}

extension OwnedByReader {
    mutating func setOwner(_ reader: MarkReader) {
        ownerId = reader.accountId
        ownerTag = reader.keyTag
    }
}

extension QueuedMark: OwnedByReader {}
