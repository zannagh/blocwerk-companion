import Foundation

/// What the last run did with one activity, so that a session never stays out of Health without a word.
enum HealthSaveOutcome: Codable, Equatable, Sendable {
    case saved
    /// Written once the time for a Watch workout is over, while the app is open; nil while the session is still going.
    case waiting(Date?)
    case notSaved(HealthSaveHold)
    /// Its workout is in Health, but reading others is refused, so a change since is not written.
    case keptNotUpdated
    /// Health or the instance refused; the next run tries again.
    case failed(String)
}
