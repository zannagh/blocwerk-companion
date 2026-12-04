import Foundation

enum HealthSaveRecordStatus: String, Codable, Sendable {
    case saved
    /// Removed by the app; it may be written again.
    case removed
    /// Deleted by the climber, in Health or with the settings item: not written again.
    case deletedByUser
}
