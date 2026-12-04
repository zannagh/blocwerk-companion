import Foundation

/// What this iPhone did with one activity in Health.
struct HealthSaveRecord: Codable, Equatable, Sendable {
    var status: HealthSaveRecordStatus
    var version: Int
    var start: Date
}
