import Foundation

/// A workout in Health that this app wrote.
struct HealthOwnWorkout: Hashable, Identifiable, Sendable {
    let id: UUID
    let sync: HealthSyncID
    let version: Int
    let start: Date
    let end: Date
    /// The rating this app related to it.
    var effort: Int? = nil
    /// Ratings of the same activity that belong to no version of it but this one's predecessors: HealthKit keeps a
    /// rating when the workout it belongs to is deleted.
    var hasStrayEfforts = false
}
