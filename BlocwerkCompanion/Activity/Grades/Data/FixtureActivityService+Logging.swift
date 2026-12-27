import Foundation

/// `-bwTabSamples older` is an instance without these routes; `failing` has no connection.
extension FixtureActivityService {
    func openPastSession(_ request: PastOpenRequest) async throws -> ClimbingSession {
        if DebugLaunch.tabSamples?.contains("older") == true {
            throw APIError.status(404)
        }
        if DebugLaunch.tabSamples?.contains("failing") == true {
            throw URLError(.notConnectedToInternet)
        }
        let start = try Date(request.startedAt, strategy: Date.ISO8601FormatStyle(timeZoneSeparator: .colon))
        return ClimbingSession(
            id: UUID(), wallId: request.wallId, startedAt: start,
            endedAt: start.addingTimeInterval(Double(request.minutes) * 60), gymId: request.gymId,
            loggingOpenedAt: now)
    }

    func finishLogging(_ id: UUID) async throws -> ClimbingSession {
        ClimbingSession(id: id, wallId: nil, startedAt: now, endedAt: now)
    }
}
