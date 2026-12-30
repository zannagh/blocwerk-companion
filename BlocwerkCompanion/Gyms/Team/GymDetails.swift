import Foundation

/// All of a gym that `PUT /api/v1/gyms/{gymId}` replaces, and the reader's role in it: a change of name or address
/// sends the rest back as it was read.
struct GymDetails: Codable, Equatable, Sendable {
    let id: UUID
    var name: String
    var kind: String
    var address: String
    var latitude: Double?
    var longitude: Double?
    var externalGymId: UUID?
    var isHidden = false
    /// `Admin` or `Moderator`; nil for a climber.
    var myRole: String?
    /// Nil from a server that does not say: no switch is offered then.
    var climbersAddBoulders: Bool?

    var isTeam: Bool { myRole != nil }
    var isAdmin: Bool { myRole == GymTeamRole.admin.rawValue }
}

enum GymTeamRole: String, Codable, CaseIterable, Sendable {
    case moderator = "Moderator"
    case admin = "Admin"
}

/// Somebody who runs the gym, as `GET /api/v1/gyms/{gymId}/members` lists them.
struct GymMember: Codable, Equatable, Identifiable, Sendable {
    let userId: UUID
    let name: String
    let role: String
    /// The gym's maintainer, whose role nobody changes here.
    let isOwner: Bool

    var id: UUID { userId }
    var roleWords: String { isOwner ? "Maintainer" : role }
}
