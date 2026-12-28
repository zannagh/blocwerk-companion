import Foundation

/// The instance's Apple Health routes.
protocol HealthService: Sendable {
    /// Which instance: what this iPhone remembers is kept per instance.
    var partition: String { get }
    /// The instance alone, for what is marked in Health.
    var instanceKey: String { get }
    /// nil from an instance without the routes: the app then shows nothing of Health.
    func optIn() async throws -> HealthOptIn?
    /// Opting out deletes the stored Health times and ratings on the instance.
    func setOptIn(_ enabled: Bool) async throws -> HealthOptIn
    /// Takes back the ratings from Health in the effort statistics (`false`); the times stay.
    func setRatingsCount(_ enabled: Bool) async throws -> HealthOptIn
    func activities(since: Date) async throws -> [HealthSyncActivity]
    func setTime(_ update: HealthTimeUpdate) async throws -> HealthSendResult
    func clearTime(_ activityId: UUID) async throws
    /// false only when the instance says the activity is gone.
    func hasActivity(_ id: UUID) async throws -> Bool
    /// When the open live session started; nil with none.
    func openSessionStart() async throws -> Date?
}
