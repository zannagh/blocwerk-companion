import Foundation

/// What this iPhone did with one activity in Health.
struct HealthSaveRecord: Codable, Equatable, Sendable {
    var status: HealthSaveRecordStatus
    var version: Int
    var start: Date
    /// The rating this iPhone set on that version: missing from it later, the climber deleted it in Health.
    var effort: Int? = nil
    /// The estimated kcal written with that version.
    var energy: Int? = nil
    /// The device mark on that version (`HealthDeviceMark`); nil for an unmarked one or in the files of older builds.
    var device: String? = nil
}
