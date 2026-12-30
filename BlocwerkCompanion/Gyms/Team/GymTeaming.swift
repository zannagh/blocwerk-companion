import Foundation

/// A gym's name, address and team, for the people who run it.
protocol GymTeaming: Sendable {
    /// Nil for a gym that is not there, or hidden from this reader.
    func details(of gymId: UUID) async throws -> GymDetails?
    func save(_ details: GymDetails) async throws
    func setClimbersAddBoulders(_ allowed: Bool, in gymId: UUID) async throws
    func members(of gymId: UUID) async throws -> [GymMember]
    func setRole(_ role: GymTeamRole, of userId: UUID, in gymId: UUID) async throws
    /// Takes somebody's role away, or gives up one's own.
    func removeMember(_ userId: UUID, from gymId: UUID) async throws
}

extension GymTeaming {
    func details(of gymId: UUID) async throws -> GymDetails? { nil }
    func save(_ details: GymDetails) async throws { throw APIError.status(404) }
    func setClimbersAddBoulders(_ allowed: Bool, in gymId: UUID) async throws { throw APIError.status(404) }
    func members(of gymId: UUID) async throws -> [GymMember] { throw APIError.status(404) }
    func setRole(_ role: GymTeamRole, of userId: UUID, in gymId: UUID) async throws { throw APIError.status(404) }
    func removeMember(_ userId: UUID, from gymId: UUID) async throws { throw APIError.status(404) }
}

extension APIGymService {
    func details(of gymId: UUID) async throws -> GymDetails? {
        try await client.getOptional(GymPaths.gym(gymId))
    }

    func save(_ details: GymDetails) async throws {
        let body = Draft(
            name: details.name, kind: details.kind, address: details.address, latitude: details.latitude,
            longitude: details.longitude, externalGymId: details.externalGymId)
        try await client.wordedAction("PUT", GymPaths.gym(details.id), body: body)
    }

    func setClimbersAddBoulders(_ allowed: Bool, in gymId: UUID) async throws {
        try await client.wordedAction("PUT", "\(GymPaths.gym(gymId))/climbers-add-boulders", body: ["allowed": allowed])
    }

    func members(of gymId: UUID) async throws -> [GymMember] {
        try await client.getDocument(GymPaths.members(gymId))
    }

    func setRole(_ role: GymTeamRole, of userId: UUID, in gymId: UUID) async throws {
        try await client.wordedAction("PUT", GymPaths.member(userId, in: gymId), body: ["role": role.rawValue])
    }

    func removeMember(_ userId: UUID, from gymId: UUID) async throws {
        try await client.wordedAction("DELETE", GymPaths.member(userId, in: gymId))
    }

    private struct Draft: Encodable {
        let name: String
        let kind: String
        let address: String
        let latitude: Double?
        let longitude: Double?
        let externalGymId: UUID?
    }
}

extension GymPaths {
    static func members(_ gymId: UUID) -> String {
        "\(gym(gymId))/members"
    }

    static func member(_ userId: UUID, in gymId: UUID) -> String {
        "\(members(gymId))/\(WallPaths.id(userId))"
    }
}
