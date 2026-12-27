import Foundation

/// `-bwTabSamples logging` answers as the instance does and keeps the sample session's new day and length while the
/// app runs; `older` is an instance without the route, `failing` has no connection.
extension FixtureActivityService {
    func changeSessionTime(_ id: UUID, to request: SessionTimeRequest) async throws -> SessionTimeMove {
        if DebugLaunch.tabSamples?.contains("older") == true {
            throw APIError.status(404)
        }
        if DebugLaunch.tabSamples?.contains("failing") == true {
            throw URLError(.notConnectedToInternet)
        }
        let before = DebugLaunch.sampleLogging
        let start = try Date(request.startedAt, strategy: Date.ISO8601FormatStyle(timeZoneSeparator: .colon))
        FixtureLoggingState.move(start: start, minutes: request.minutes)
        let after = DebugLaunch.sampleLogging
        let minutes = Int((before.endedAt?.timeIntervalSince(before.startedAt) ?? 0) / 60)
        return SessionTimeMove(
            session: after,
            from: SessionTimeRequest(startedAt: PastSessionRequest.instant(before.startedAt, in: .current), minutes: minutes),
            canUndo: true, message: "Moved to \(after.shortDay), \(after.timeRange).")
    }
}
