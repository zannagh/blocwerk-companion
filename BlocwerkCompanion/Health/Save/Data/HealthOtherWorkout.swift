import Foundation

/// A workout in Health that another source wrote: a Watch, another app or another device.
struct HealthOtherWorkout: Hashable, Sendable {
    let start: Date
    let end: Date
    /// Only a climbing workout makes this app's own one a duplicate.
    let isClimbing: Bool

    var interval: DateInterval {
        DateInterval(start: start, end: max(start, end))
    }
}
