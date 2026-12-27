import Foundation

/// `-bwTabSamples older` is an instance without these routes; `failing` has no connection; `logging` has a past session
/// open (see `startGymSession`).
extension FixtureActivityService {
    func openPastSession(_ request: PastOpenRequest) async throws -> ClimbingSession {
        if DebugLaunch.tabSamples?.contains("older") == true {
            throw APIError.status(404)
        }
        if DebugLaunch.tabSamples?.contains("failing") == true {
            throw URLError(.notConnectedToInternet)
        }
        let start = try Date(request.startedAt, strategy: Date.ISO8601FormatStyle(timeZoneSeparator: .colon))
        var session = ClimbingSession(
            id: UUID(), wallId: request.wallId, startedAt: start,
            endedAt: start.addingTimeInterval(Double(request.minutes) * 60), gymId: request.gymId,
            loggingOpenedAt: now)
        // The server joins the session to the activity of that length; so does the fixture.
        session.activityId = ActivityFixtures.activities(now: now).first { $0.durationMinutes == request.minutes }?.id
        session.wallName = request.wallId == nil ? nil : "Home Wall"
        session.gymName = request.gymId == nil ? nil : "Boulder Gym"
        return session
    }

    func loggingSession() async throws -> ClimbingSession? {
        DebugLaunch.tabSamples?.contains("logging") == true && !FixtureLoggingState.isFinished ? DebugLaunch.sampleLogging : nil
    }

    func finishLogging(_ id: UUID) async throws -> ClimbingSession {
        FixtureLoggingState.finish()
        return ClimbingSession(id: id, wallId: nil, startedAt: now, endedAt: now)
    }
}
