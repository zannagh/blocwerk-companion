import Foundation

/// What an invitation offers whoever opened its link. It names nobody.
struct GymInvitationOffer: Codable, Equatable, Sendable {
    let gymId: UUID
    let gymName: String
    let gymAddress: String
    /// `Admin` or `Moderator`.
    let role: String
    let expiresAt: Date
    /// They hold this role, or a higher one, already.
    let alreadyHeld: Bool

    var isAdmin: Bool { role == GymTeamRole.admin.rawValue }
}
