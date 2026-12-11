import Foundation

/// Body of `POST /api/v1/walls/{w}/hold-links`.
struct HoldLinkRequest: Codable, Hashable, Sendable {
    let holdAId: UUID
    let holdBId: UUID
}
