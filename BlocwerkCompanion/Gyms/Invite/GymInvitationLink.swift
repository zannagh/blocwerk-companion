import Foundation

/// A new invitation, answered this once: whoever opens the link first and accepts gets the role.
struct GymInvitationLink: Codable, Equatable, Sendable {
    let url: URL
    let expiresAt: Date
}
