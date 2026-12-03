import Foundation
@testable import Blocwerk

/// An instance with Health routes in memory; `supported = false` is a server without them.
final class FakeHealthService: HealthService, @unchecked Sendable {
    let partition = "test"
    var supported = true
    var enabled = false
    var since: Date?
    var list: [HealthSyncActivity] = []
    var openStart: Date?
    var result = HealthSendResult.saved
    private(set) var sent: [HealthTimeUpdate] = []
    private(set) var cleared: [UUID] = []

    func optIn() async throws -> HealthOptIn? {
        supported ? HealthOptIn(enabled: enabled, since: since) : nil
    }

    func setOptIn(_ enabled: Bool) async throws -> HealthOptIn {
        self.enabled = enabled
        since = enabled ? HealthTestData.now : nil
        return HealthOptIn(enabled: enabled, since: since)
    }

    func activities(since: Date) async throws -> [HealthSyncActivity] {
        list.filter { $0.startedAt >= since }
    }

    func setTime(_ update: HealthTimeUpdate) async throws -> HealthSendResult {
        sent.append(update)
        return result
    }

    func clearTime(_ activityId: UUID) async throws {
        cleared.append(activityId)
    }

    func openSessionStart() async throws -> Date? {
        openStart
    }
}
