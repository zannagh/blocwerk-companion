import Foundation

/// What was reported in a gym's sections, for the people who run it.
protocol GymReporting: Sendable {
    /// Newest first, the closed ones too without `openOnly`; nil from an instance without the route.
    func reports(of gymId: UUID, openOnly: Bool) async throws -> [GymReport]?
    /// Closes a report and leaves what was reported.
    func keep(report id: UUID, in gymId: UUID) async throws
    /// Deletes the comment or clip, or takes the boulder down, and closes every open report on it.
    func remove(report id: UUID, in gymId: UUID) async throws
}

extension GymReporting {
    func reports(of gymId: UUID, openOnly: Bool) async throws -> [GymReport]? { nil }
    func keep(report id: UUID, in gymId: UUID) async throws { throw APIError.status(404) }
    func remove(report id: UUID, in gymId: UUID) async throws { throw APIError.status(404) }
}

extension APIGymService {
    func reports(of gymId: UUID, openOnly: Bool) async throws -> [GymReport]? {
        try await client.getOptional("\(GymPaths.reports(gymId))?status=\(openOnly ? "open" : "all")")
    }

    func keep(report id: UUID, in gymId: UUID) async throws {
        try await client.wordedAction("POST", "\(GymPaths.report(id, in: gymId))/dismiss")
    }

    func remove(report id: UUID, in gymId: UUID) async throws {
        try await client.wordedAction("POST", "\(GymPaths.report(id, in: gymId))/remove")
    }
}

extension GymPaths {
    static func reports(_ gymId: UUID) -> String {
        "\(gym(gymId))/reports"
    }

    static func report(_ id: UUID, in gymId: UUID) -> String {
        "\(reports(gymId))/\(WallPaths.id(id))"
    }
}
