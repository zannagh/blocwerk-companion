import Foundation

/// A mark write in the queue: what, on which boulder of which wall, and when it was made.
struct QueuedMark: Codable, Hashable, Sendable, Identifiable {
    var id = UUID()
    let wallId: UUID
    let boulderId: UUID
    let action: MarkAction
    var createdAt = Date.now
    /// The account that made it; only that account sends it. Nil while the instance had not said who is signed in (the
    /// app was opened without a signal).
    var ownerId: UUID?
    /// The fingerprint of the key it was made under (`MarkReader.tag`), never the key. Nil from older builds.
    var ownerTag: String?

    /// Stands for a key nobody knows any more: it matches no fingerprint.
    static let unknownTag = "unknown"
}
