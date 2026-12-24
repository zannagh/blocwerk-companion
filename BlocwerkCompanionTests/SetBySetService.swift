import Foundation
import Synchronization
@testable import Blocwerk

/// An instance that keeps sessions by their key as the real one does: a state that is not newer changes nothing, and a
/// session that was thrown away does not come back.
@MainActor
final class SetBySetService: ActivityService {
    nonisolated let cacheIdentity = "test"
    private(set) var saved: [UUID: TrainingSoFarRequest] = [:]
    private(set) var ids: [UUID: UUID] = [:]
    private(set) var gone: Set<UUID> = []
    private(set) var sends: [Int] = []
    private(set) var whole: [UUID?] = []
    var failure: (any Error)?
    /// Sessions refused by themselves, whatever else goes through.
    var refuses: [UUID: APIError] = [:]
    /// Set: a send waits here until `letGo`.
    var holds = false
    private var waiting: [CheckedContinuation<Void, Never>] = []

    func letGo() {
        holds = false
        waiting.forEach { $0.resume() }
        waiting.removeAll()
    }

    @MainActor func saveTraining(_ kind: TrainingKind, key: UUID, soFar request: TrainingSoFarRequest) async throws -> UUID {
        sends.append(request.revision)
        if holds {
            await withCheckedContinuation { waiting.append($0) }
        }
        if let failure {
            throw failure
        }
        if let refusal = refuses[key] {
            throw refusal
        }
        if gone.contains(key) {
            throw APIError.status(410)
        }
        if request.revision > saved[key]?.revision ?? 0 {
            saved[key] = request
        }
        let id = ids[key] ?? UUID()
        ids[key] = id
        return id
    }

    @MainActor func throwAwayTraining(_ kind: TrainingKind, key: UUID) async throws {
        if let failure {
            throw failure
        }
        saved[key] = nil
        gone.insert(key)
    }

    @MainActor func saveHangboard(_ request: SaveHangboardRequest) async throws { whole.append(request.clientRequestId) }
    @MainActor func savePullups(_ request: SavePullupRequest) async throws { whole.append(request.clientRequestId) }
    func progression() async throws -> Progression { try await FixtureActivityService().progression() }
    func activities() async throws -> [ActivitySummary] { [] }
    func activity(_ id: UUID) async throws -> ActivityDetail? { nil }
    func grid() async throws -> [DayActivity] { [] }
    func activeSession() async throws -> ClimbingSession? { nil }
    func startSession(wallId: UUID) async throws -> ClimbingSession { try await FixtureActivityService().startSession(wallId: wallId) }
    func endSession() async throws {}
    func walls() async throws -> [MeWall] { [] }
    func deleteHangboard(_ id: UUID) async throws {}
    func deletePullups(_ id: UUID) async throws {}
}
