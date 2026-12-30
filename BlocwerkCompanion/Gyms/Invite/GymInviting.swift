import Foundation

/// Invitations to help run a gym: what its admins make and take back, and what the invited person accepts.
protocol GymInviting: Sendable {
    /// The unanswered ones, the oldest first; nil from an instance without the route.
    func invitations(of gymId: UUID) async throws -> [GymInvitation]?
    /// Makes one and answers its link, this once.
    func invite(as role: GymTeamRole, to gymId: UUID) async throws -> GymInvitationLink
    func takeBack(invitation id: UUID, of gymId: UUID) async throws
    /// What the link with `token` offers; changes nothing. One that does not work is `APIError.rejected`.
    func openInvitation(_ token: String) async throws -> GymInvitationOffer
    /// The reader helps run the gym from now on: its id.
    func acceptInvitation(_ token: String) async throws -> UUID
}

extension GymInviting {
    func invitations(of gymId: UUID) async throws -> [GymInvitation]? { nil }
    func invite(as role: GymTeamRole, to gymId: UUID) async throws -> GymInvitationLink { throw APIError.status(404) }
    func takeBack(invitation id: UUID, of gymId: UUID) async throws { throw APIError.status(404) }
    func openInvitation(_ token: String) async throws -> GymInvitationOffer { throw APIError.status(404) }
    func acceptInvitation(_ token: String) async throws -> UUID { throw APIError.status(404) }
}

extension APIGymService {
    func invitations(of gymId: UUID) async throws -> [GymInvitation]? {
        try await client.getOptional(GymPaths.invitations(gymId))
    }

    func invite(as role: GymTeamRole, to gymId: UUID) async throws -> GymInvitationLink {
        try await client.worded("POST", GymPaths.invitations(gymId), body: ["role": role.rawValue])
    }

    func takeBack(invitation id: UUID, of gymId: UUID) async throws {
        try await client.wordedAction("DELETE", "\(GymPaths.invitations(gymId))/\(WallPaths.id(id))")
    }

    // The token goes in the body, so that it is in no address and no log.
    func openInvitation(_ token: String) async throws -> GymInvitationOffer {
        try await client.worded("POST", "\(GymPaths.gyms)/invitations/open", body: ["token": token])
    }

    func acceptInvitation(_ token: String) async throws -> UUID {
        let joined: Joined = try await client.worded("POST", "\(GymPaths.gyms)/invitations/accept", body: ["token": token])
        return joined.gymId
    }

    private struct Joined: Decodable {
        let gymId: UUID
    }
}

extension GymPaths {
    static func invitations(_ gymId: UUID) -> String {
        "\(gym(gymId))/invitations"
    }
}
