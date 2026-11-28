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
}
