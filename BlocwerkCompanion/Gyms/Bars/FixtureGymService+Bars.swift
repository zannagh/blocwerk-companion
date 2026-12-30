import Foundation

/// Who is barred from the sample gym while the app runs.
actor FixtureGymBars {
    static let shared = FixtureGymBars()

    private(set) var all = [
        GymBar(
            id: UUID(uuidString: "6b1b0c2e-1111-4a6f-9c11-00000000d301")!, name: nil, fromKind: "Comment",
            since: .now.addingTimeInterval(-500_000)),
        GymBar(
            id: UUID(uuidString: "6b1b0c2e-1111-4a6f-9c11-00000000d302")!, name: "Robin Keller", fromKind: "Boulder",
            since: .now.addingTimeInterval(-900_000)),
    ]

    func add(_ subject: GymBarSubject) {
        all.insert(GymBar(id: UUID(), name: nil, fromKind: subject.kind?.rawValue, since: .now), at: 0)
    }

    func remove(_ id: UUID) {
        all.removeAll { $0.id == id }
    }
}

extension FixtureGymService {
    func bars(of gymId: UUID) async throws -> [GymBar]? {
        await FixtureGymBars.shared.all
    }

    func bar(_ subject: GymBarSubject, from gymId: UUID) async throws {
        await FixtureGymBars.shared.add(subject)
    }

    func lift(bar id: UUID, in gymId: UUID) async throws {
        await FixtureGymBars.shared.remove(id)
    }

    func takeDownAll(ofBar id: UUID, in gymId: UUID) async throws -> Int {
        7
    }
}
