import Foundation

/// What one activity is for Health, before anything is looked up there.
enum HealthSaveStep: Equatable, Sendable {
    case write(DateInterval)
    /// Not over yet; with the time it can be looked at again, if known.
    case wait(Date?)
    /// Never a workout of its own.
    case skip
}
