import Foundation

/// One boulder's people and flags (`GET /api/v1/walls/{w}/boulder-meta`), which the boulders document leaves out
/// because share links read it too.
struct BoulderMeta: Codable, Hashable, Sendable {
    let boulderId: UUID
    let createdByUserId: UUID?
    let setterIds: [UUID]
    let hasBetaVideo: Bool
    let needsReview: Bool
    let canEdit: Bool
    /// How many of its holds moved or were not found again at the update it needs review for. Nil for who may not edit it
    /// and from an instance that does not say: that is not 0.
    var movedHolds: Int?
    /// The reader can put it in the archive now. Nil from an instance that does not say: its archive may refuse.
    var canArchive: Bool?
}
