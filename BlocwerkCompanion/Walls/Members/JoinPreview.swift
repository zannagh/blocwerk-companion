import Foundation

/// `GET /api/v1/join/{token}`: what an invite is for, without joining.
struct JoinPreview: Codable, Hashable, Sendable {
    let wallId: UUID
    let name: String
    let memberCount: Int
}
