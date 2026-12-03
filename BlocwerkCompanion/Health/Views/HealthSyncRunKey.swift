import Foundation

/// What starts another Health run.
struct HealthSyncRunKey: Equatable {
    let instance: URL?
    let ready: Bool
    let sessionChanges: Int
}
