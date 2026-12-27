import Foundation

/// Sample gyms for screenshots: `-bwTabSamples gyms`, with `session` while one is open on a wall, with `session,gym` while
/// one is open in the first of them.
struct FixtureGymService: GymService {
    static let gymId = UUID(uuidString: "6b1b0c2e-1111-4a6f-9c11-00000000a001")!

    var cacheIdentity: String { "fixture" }

    static let secondGymId = UUID(uuidString: "6b1b0c2e-1111-4a6f-9c11-00000000a002")!

    private let samples = [
        Gym(id: Self.gymId, name: "Boulder Gym", address: "Hallenstraße 4, 80331 Munich",
            myRole: DebugLaunch.sectionRole == "team" ? "Moderator" : nil),
        Gym(id: Self.secondGymId, name: "Blockhaus",
            address: "Am Alten Güterbahnhof 12, 86150 Augsburg", syncedFromTopLogger: true),
    ]

    /// With the stars the reader has kept, where the instance has stars.
    private var all: [Gym] {
        samples.map { sample in
            var gym = sample
            gym.isFavourite = FixtureGymKept.shared.isOlder ? nil : FixtureGymKept.shared.isStarred(sample.id)
            return gym
        }
    }

    func gyms(page: Int) async throws -> GymsResponse? {
        GymsResponse(gyms: all, nextPage: nil)
    }

    func search(name: String, town: String) async throws -> [Gym] {
        all.filter {
            $0.name.localizedCaseInsensitiveContains(name) && (town.isEmpty || $0.address.localizedCaseInsensitiveContains(town))
        }
    }

    func gym(_ id: UUID) async throws -> Gym? {
        let own = try await mine() ?? []
        return (all + own).first { $0.id == id }
    }

    func walls(of gymId: UUID) async throws -> [GymWall] {
        [
            GymWall(id: DebugLaunch.sampleWallId, name: "Wide", photoSha256: nil),
            GymWall(id: UUID(uuidString: "6b1b0c2e-1111-4a6f-9c11-00000000b002")!, name: "Spray wall", photoSha256: nil),
        ]
    }

    func climbs(in gymId: UUID) async throws -> [GymClimb] {
        let logged: [(String, AscentType)] = [
            ("6B", .send), ("6A+", .flash), ("6C", .attempt), ("6B+", .attempt), ("5+", .flash), ("6A", .send),
        ]
        return logged.enumerated().map { index, climb in
            GymClimb(
                id: UUID(uuidString: "6b1b0c2e-1111-4a6f-9c11-00000000c00\(index)")!, grade: climb.0, type: climb.1,
                loggedAt: Date.now.addingTimeInterval(Double(-index) * 480 - 90_000))
        }
    }
}
