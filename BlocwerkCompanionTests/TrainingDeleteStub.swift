import Foundation
import Synchronization
@testable import Blocwerk

/// The fixtures, recording the training rows and activities deleted; a `failure` makes each delete throw it. A
/// deleted activity leaves the list unless `keepsDeleted` (an instance that answered 404 but still has it).
final class TrainingDeleteStub: ActivityService {
    let base: FixtureActivityService
    let failure: APIError?
    let keepsDeleted: Bool
    private let deletes = Mutex<[String]>([])
    private let reads = Mutex(0)

    init(now: Date, failure: APIError? = nil, keepsDeleted: Bool = false) {
        base = FixtureActivityService(now: now)
        self.failure = failure
        self.keepsDeleted = keepsDeleted
    }

    var deleted: [String] { deletes.withLock { $0 } }
    var readCount: Int { reads.withLock { $0 } }
    var cacheIdentity: String { "training-delete-stub" }

    func deleteHangboard(_ id: UUID) async throws {
        try record("hangboard \(id)")
    }

    func deletePullups(_ id: UUID) async throws {
        try record("pullups \(id)")
    }

    func deleteActivity(_ id: UUID) async throws {
        try record("activity \(id)")
    }

    private func record(_ entry: String) throws {
        deletes.withLock { $0.append(entry) }
        if let failure {
            throw failure
        }
    }

    func activity(_ id: UUID) async throws -> ActivityDetail? {
        reads.withLock { $0 += 1 }
        return try await base.activity(id)
    }

    func progression() async throws -> Progression { try await base.progression() }
    func activities() async throws -> [ActivitySummary] {
        let gone = keepsDeleted ? [] : deleted.filter { $0.hasPrefix("activity ") }
        return try await base.activities().filter { !gone.contains("activity \($0.id)") }
    }
    func grid() async throws -> [DayActivity] { try await base.grid() }
    func activeSession() async throws -> ClimbingSession? { nil }
    func startSession(wallId: UUID) async throws -> ClimbingSession { try await base.startSession(wallId: wallId) }
    func endSession() async throws {}
    func walls() async throws -> [MeWall] { [] }
    func saveHangboard(_ request: SaveHangboardRequest) async throws {}
    func savePullups(_ request: SavePullupRequest) async throws {}
}
