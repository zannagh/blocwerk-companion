import Foundation
@testable import Blocwerk

/// An instance with Health routes in memory; `supported = false` is a server without them.
final class FakeHealthService: HealthService, @unchecked Sendable {
    let partition = "test"
    let instanceKey = "here"
    /// On the instance but not in the list.
    var unlisted: Set<UUID> = []
    var fails = false
    var supported = true
    var offline = false
    /// Holds an opt-out on its way to the instance.
    var beforeOptOut: (@Sendable () async -> Void)?
    /// Answers given before `result`, one per send.
    var results: [HealthSendResult] = []
    var enabled = false
    var since: Date?
    var ratingsCountSince: Date?
    var list: [HealthSyncActivity] = []
    var openStart: Date?
    /// Runs while the list is read, as if the climber did something during a run.
    var whileListing: (@Sendable () -> Void)?
    var result = HealthSendResult.saved
    private(set) var sent: [HealthTimeUpdate] = []
    private(set) var cleared: [UUID] = []

    func optIn() async throws -> HealthOptIn? {
        try reach()
        return supported ? HealthOptIn(enabled: enabled, since: since, ratingsCountSince: ratingsCountSince) : nil
    }

    func setOptIn(_ enabled: Bool) async throws -> HealthOptIn {
        try reach()
        if !enabled {
            await beforeOptOut?()
        }
        // As the instance does: opting in again keeps the first day.
        if enabled != self.enabled {
            since = enabled ? HealthTestData.now : nil
        }
        self.enabled = enabled
        return HealthOptIn(enabled: enabled, since: since)
    }

    func setRatingsCount(_ enabled: Bool) async throws -> HealthOptIn {
        try reach()
        ratingsCountSince = enabled ? HealthTestData.now : nil
        return HealthOptIn(enabled: self.enabled, since: since, ratingsCountSince: ratingsCountSince)
    }

    func hasActivity(_ id: UUID) async throws -> Bool {
        unlisted.contains(id) || list.contains { $0.id == id }
    }

    func activities(since: Date) async throws -> [HealthSyncActivity] {
        if fails {
            throw APIError.status(503)
        }
        whileListing?()
        return list.filter { $0.startedAt >= since }
    }

    func setTime(_ update: HealthTimeUpdate) async throws -> HealthSendResult {
        sent.append(update)
        return results.isEmpty ? result : results.removeFirst()
    }

    func clearTime(_ activityId: UUID) async throws {
        cleared.append(activityId)
    }

    func openSessionStart() async throws -> Date? {
        openStart
    }

    private func reach() throws {
        if offline {
            throw URLError(.notConnectedToInternet)
        }
    }
}
