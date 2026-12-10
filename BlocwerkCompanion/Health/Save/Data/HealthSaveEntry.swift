import Foundation

/// One activity's outcome as kept for the settings and its page.
struct HealthSaveEntry: Codable, Equatable, Sendable {
    /// The activity's start, to name it in the settings.
    let start: Date
    let outcome: HealthSaveOutcome
}
