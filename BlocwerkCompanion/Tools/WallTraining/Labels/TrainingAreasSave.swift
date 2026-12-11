import Foundation

/// Body of `PUT …/projects/{id}/areas`: every area and the whole-image statement, against a stamp.
struct TrainingAreasSave: Codable, Hashable, Sendable {
    let stamp: Int
    let areas: [TrainingLabelArea]
    let wholeImageChecked: Bool
}
