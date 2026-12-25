import Foundation

/// A mark write in the queue: what, on which boulder of which wall, and when it was made. A climb by grade is on no
/// boulder: its `wallId` is the gym's id, or `noGym` in no gym, and its `boulderId` is its client request id.
struct QueuedMark: Codable, Hashable, Sendable, Identifiable {
    var id = UUID()
    let wallId: UUID
    let boulderId: UUID
    let action: MarkAction
    var createdAt = Date.now
    var ownerId: UUID?
    var ownerTag: String?
}
