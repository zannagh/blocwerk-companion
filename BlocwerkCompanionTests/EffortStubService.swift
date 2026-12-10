import Foundation
import Synchronization
@testable import Blocwerk

/// The fixtures, with effort and session-rating saves that can be made to fail and an activity that can be made to
/// vanish. Every read carries `sessionRating`.
final class EffortStubService: ActivityService {
    let base: FixtureActivityService
    let failure: APIError?
    let isGone: Bool
    let sessionRating: SessionRating
    private let saves = Mutex<[Int?]>([])
    private let ratingSaves = Mutex<[Int?]>([])
    private let reads = Mutex(0)

    init(now: Date, failure: APIError? = nil, isGone: Bool = false, sessionRating: SessionRating = .unsupported) {
        base = FixtureActivityService(now: now)
        self.failure = failure
        self.isGone = isGone
        self.sessionRating = sessionRating
    }

    var saved: [Int?] { saves.withLock { $0 } }
    var savedRatings: [Int?] { ratingSaves.withLock { $0 } }
    var cacheIdentity: String { "effort-stub" }

    func setEffort(_ id: UUID, rating: Int?) async throws {
        saves.withLock { $0.append(rating) }
        if let failure {
            throw failure
        }
    }

    func setSessionRating(_ activityId: UUID, rating: Int?) async throws {
        ratingSaves.withLock { $0.append(rating) }
        if let failure {
            throw failure
        }
    }

    /// With `isGone`, only the first read finds the activity.
    func activity(_ id: UUID) async throws -> ActivityDetail? {
        let count = reads.withLock { value in
            value += 1
            return value
        }
        guard !(isGone && count > 1), var detail = try await base.activity(id) else {
            return nil
        }
        detail.sessionRating = sessionRating
        return detail
    }

    func progression() async throws -> Progression { try await base.progression() }
    func activities() async throws -> [ActivitySummary] { try await base.activities() }
    func grid() async throws -> [DayActivity] { try await base.grid() }
    func activeSession() async throws -> ClimbingSession? { nil }
    func startSession(wallId: UUID) async throws -> ClimbingSession { try await base.startSession(wallId: wallId) }
    func endSession() async throws {}
    func walls() async throws -> [MeWall] { [] }
    func saveHangboard(_ request: SaveHangboardRequest) async throws {}
    func savePullups(_ request: SavePullupRequest) async throws {}
    func deleteHangboard(_ id: UUID) async throws {}
    func deletePullups(_ id: UUID) async throws {}
}
