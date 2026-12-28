import Foundation

/// The reader's requests to maintain a gym. An instance without the routes answers 404.
protocol GymClaiming: Sendable {
    /// The reader's own claims, newest first; nil from an instance without the routes.
    func claims() async throws -> [GymClaim]?
    /// Sends a claim. A refusal has its own sentence (`APIError.rejected`).
    func claim(_ gymId: UUID, relation: GymRelation, reason: String) async throws -> GymClaim
    /// Takes a waiting claim back.
    func withdraw(_ claimId: UUID) async throws
}

private struct GymClaimsResponse: Decodable {
    let claims: [GymClaim]
}

private struct GymClaimBody: Encodable {
    let relation: String
    let reason: String
}

extension APIGymService: GymClaiming {
    func claims() async throws -> [GymClaim]? {
        let read: GymClaimsResponse? = try await client.getOptional(GymPaths.claims)
        return read?.claims
    }

    func claim(_ gymId: UUID, relation: GymRelation, reason: String) async throws -> GymClaim {
        try await client.worded("POST", GymPaths.claims(of: gymId), body: GymClaimBody(relation: relation.rawValue, reason: reason))
    }

    func withdraw(_ claimId: UUID) async throws {
        try await client.wordedAction("DELETE", "\(GymPaths.claims)/\(WallPaths.id(claimId))")
    }
}
