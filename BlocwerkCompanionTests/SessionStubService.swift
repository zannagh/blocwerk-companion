import Foundation
import Synchronization
@testable import Blocwerk

/// A session service whose answers are set by the test; what it was asked is kept.
final class SessionStubService: ActivityService {
    let active: ClimbingSession?
    let answer: ClimbingSession?
    let finish: SessionFinish?
    let failure: APIError?
    let isOffline: Bool
    /// The first finish reaches the instance, but its answer is lost on the way back.
    let losesFirstFinish: Bool
    /// How the first finish fails, with `losesFirstFinish`.
    let firstFinishError: URLError.Code
    private let asked = Mutex<[String]>([])

    init(
        active: ClimbingSession? = nil, answer: ClimbingSession? = nil, finish: SessionFinish? = nil,
        failure: APIError? = nil, isOffline: Bool = false, losesFirstFinish: Bool = false,
        firstFinishError: URLError.Code = .networkConnectionLost
    ) {
        self.active = active
        self.answer = answer
        self.finish = finish
        self.failure = failure
        self.isOffline = isOffline
        self.losesFirstFinish = losesFirstFinish
        self.firstFinishError = firstFinishError
    }

    var calls: [String] { asked.withLock { $0 } }
    var cacheIdentity: String { "session-stub" }

    private func note(_ call: String) throws {
        asked.withLock { $0.append(call) }
        if isOffline {
            throw URLError(.notConnectedToInternet)
        }
    }

    func activeSession() async throws -> ClimbingSession? {
        try note("active")
        return active
    }

    func endSession() async throws {
        try note("end")
    }

    func finishSession(_ live: ClimbingSession) async throws -> SessionFinish {
        try note("finish")
        if losesFirstFinish, calls.filter({ $0 == "finish" }).count == 1 {
            throw URLError(firstFinishError)
        }
        guard let finish else { throw failure ?? APIError.status(404) }
        return finish
    }

    func setSessionProject(_ id: UUID, boulderId: UUID?) async throws -> ClimbingSession {
        try note("project")
        guard let answer else { throw failure ?? APIError.status(404) }
        return answer
    }

    func keepSession(_ live: ClimbingSession) async throws -> ClimbingSession {
        try note("keep")
        guard let answer else { throw failure ?? APIError.status(404) }
        return answer
    }

    func setEffort(_ id: UUID, rating: Int?) async throws {
        try note("effort \(rating ?? 0)")
        if let failure { throw failure }
    }

    func setSessionRating(_ activityId: UUID, rating: Int?) async throws {
        try note("rating \(rating ?? 0)")
        if let failure { throw failure }
    }

    func progression() async throws -> Progression { ActivityFixtures.progression(now: .now) }
    func activities() async throws -> [ActivitySummary] { [] }
    func activity(_ id: UUID) async throws -> ActivityDetail? { nil }
    func grid() async throws -> [DayActivity] { [] }

    func startSession(wallId: UUID) async throws -> ClimbingSession {
        try note("start")
        guard let answer else { throw failure ?? APIError.status(404) }
        return answer
    }

    func takesGradeClimbs() async throws -> Bool {
        try note("takes grades")
        return true
    }

    func startGradeSession(clientRequestId: UUID) async throws -> ClimbingSession {
        try note("start by grade")
        guard let answer else { throw failure ?? APIError.status(404) }
        return answer
    }

    func walls() async throws -> [MeWall] { [] }
    func saveHangboard(_ request: SaveHangboardRequest) async throws {}
    func savePullups(_ request: SavePullupRequest) async throws {}
    func deleteHangboard(_ id: UUID) async throws {}
    func deletePullups(_ id: UUID) async throws {}
}
