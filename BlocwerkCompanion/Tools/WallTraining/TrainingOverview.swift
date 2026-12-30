import Foundation

/// `GET /api/v1/me/wall-training`: whether the account sees Wall Training, may add work, and its quota and projects.
struct TrainingOverview: Codable, Hashable, Sendable {
    /// Switched on, or still holding projects.
    let visible: Bool
    /// An administrator switched it on: uploads and changes are allowed.
    let enabled: Bool
    let usage: TrainingUsage?
    let projects: [TrainingItem]
    /// What has to be read before the first upload or change; nil once read, and from an instance without one.
    var notice: TrainingNotice? = nil

    static let hidden = TrainingOverview(visible: false, enabled: false, usage: nil, projects: [])
}
