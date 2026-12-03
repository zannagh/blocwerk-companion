import Foundation

/// What starts another Health run.
struct HealthSyncRunKey: Equatable {
    let instance: URL?
    let account: UUID?
    let ready: Bool
    let sessionChanges: Int
}
