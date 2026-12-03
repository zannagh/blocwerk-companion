import Foundation

/// The instance's Apple Health routes.
protocol HealthService: Sendable {
    /// Which instance: what this iPhone remembers is kept per instance.
    var partition: String { get }
    /// nil from an instance without the routes: the app then shows nothing of Health.
    func optIn() async throws -> HealthOptIn?
    /// Opting out deletes the stored Health times and ratings on the instance.
    func setOptIn(_ enabled: Bool) async throws -> HealthOptIn
    func activities(since: Date) async throws -> [HealthSyncActivity]
    func setTime(_ update: HealthTimeUpdate) async throws -> HealthSendResult
    func clearTime(_ activityId: UUID) async throws
    /// When the open live session started; nil with none.
    func openSessionStart() async throws -> Date?
}
