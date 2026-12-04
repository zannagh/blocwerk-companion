import Foundation

/// One activity of `GET /api/v1/me/activities/sync`.
struct HealthSyncActivity: Codable, Hashable, Identifiable, Sendable {
    let id: UUID
    let revision: Int
    /// First and last logged item.
    let startedAt: Date
    let lastEventAt: Date
    /// The times that count, from `timeSource`.
    let start: Date
    let end: Date
    let timeSource: String
    let durationIsManual: Bool
    let gymImport: Bool
    var effort: Int? = nil
    var effortSource: String? = nil
    var durationMinutes: Int? = nil
    var boulderCount: Int? = nil
    var hangboardCount: Int? = nil
    var pullupCount: Int? = nil

    var usesHealth: Bool { timeSource == "Health" }
}
