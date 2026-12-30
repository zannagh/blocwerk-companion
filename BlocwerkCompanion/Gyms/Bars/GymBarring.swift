import Foundation

/// Barring people from a gym's sections, for the gym's admins.
protocol GymBarring: Sendable {
    /// Who is barred, the latest first; nil from an instance without the route.
    func bars(of gymId: UUID) async throws -> [GymBar]?
    /// Also when they are barred already: the instance does not tell the two apart.
    func bar(_ subject: GymBarSubject, from gymId: UUID) async throws
    func lift(bar id: UUID, in gymId: UUID) async throws
    /// Deletes what somebody barred wrote and takes down the boulders they added: how many went. Needs the bar.
    func takeDownAll(ofBar id: UUID, in gymId: UUID) async throws -> Int
}

extension GymBarring {
    func bars(of gymId: UUID) async throws -> [GymBar]? { nil }
    func bar(_ subject: GymBarSubject, from gymId: UUID) async throws { throw APIError.status(404) }
    func lift(bar id: UUID, in gymId: UUID) async throws { throw APIError.status(404) }
    func takeDownAll(ofBar id: UUID, in gymId: UUID) async throws -> Int { throw APIError.status(404) }
}

extension APIGymService {
    func bars(of gymId: UUID) async throws -> [GymBar]? {
        try await client.getOptional(GymPaths.bars(gymId))
    }

    func bar(_ subject: GymBarSubject, from gymId: UUID) async throws {
        if let reportId = subject.reportId {
            try await client.wordedAction("POST", "\(GymPaths.report(reportId, in: gymId))/bar")
        } else {
            let body = ["kind": subject.kind?.rawValue ?? "", "targetId": WallPaths.id(subject.targetId)]
            try await client.wordedAction("POST", GymPaths.bars(gymId), body: body)
        }
    }

    func lift(bar id: UUID, in gymId: UUID) async throws {
        try await client.wordedAction("DELETE", GymPaths.bar(id, in: gymId))
    }

    func takeDownAll(ofBar id: UUID, in gymId: UUID) async throws -> Int {
        let answer: TakenDown = try await client.worded("POST", "\(GymPaths.bar(id, in: gymId))/take-down")
        return answer.takenDown
    }

    private struct TakenDown: Decodable {
        let takenDown: Int
    }
}

extension GymPaths {
    static func bars(_ gymId: UUID) -> String {
        "\(gym(gymId))/bars"
    }

    static func bar(_ id: UUID, in gymId: UUID) -> String {
        "\(bars(gymId))/\(WallPaths.id(id))"
    }
}
