import Foundation

/// A mark write in the queue: what, on which boulder of which wall, and when it was made.
struct QueuedMark: Codable, Hashable, Sendable, Identifiable {
    var id = UUID()
    let wallId: UUID
    let boulderId: UUID
    let action: MarkAction
    var createdAt = Date.now
    /// The account that made it; only that account sends it. Nil for writes of no account (the fixtures).
    var ownerId: UUID?
}
