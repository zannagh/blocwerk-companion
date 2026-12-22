import Foundation

extension FixtureActivityService {
    static func finish(of session: ClimbingSession) -> SessionFinish {
        var detail = ActivityFixtures.detail(of: ActivityFixtures.activities(now: .now)[1].id, now: .now)
        detail?.effort = .unrated
        detail?.sessionRating = .unrated
        return SessionFinish(session: session, activity: detail)
    }

    func finishSession(_ live: ClimbingSession) async throws -> SessionFinish {
        Self.finish(of: live)
    }

    func setSessionProject(_ id: UUID, boulderId: UUID?) async throws -> ClimbingSession {
        DebugLaunch.sampleSession(boulderId == nil ? [] : ["project"])
    }

    func keepSession(_ live: ClimbingSession) async throws -> ClimbingSession {
        DebugLaunch.sampleSession(["project"])
    }

    func setSessionRating(_ activityId: UUID, rating: Int?) async throws {}
}
