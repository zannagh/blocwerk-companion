import Foundation

/// A climbing workout read from Apple Health on this iPhone. It never leaves the phone as such: only a start, an end
/// and an effort rating go to the instance.
struct HealthWorkout: Hashable, Identifiable, Sendable {
    let id: UUID
    let start: Date
    let end: Date
    /// The climber's own effort rating of it in Health, 1 to 10.
    var effort: Int? = nil
    /// Reading the rating failed: whatever the instance holds stays.
    var effortUnreadable = false

    var duration: TimeInterval { end.timeIntervalSince(start) }
}
