import Foundation

/// A session with all its sets so far (`PUT …/training/{kind}/by-key/{key}`). Every send holds the whole state.
struct TrainingSoFarRequest: Codable, Equatable, Sendable {
    /// Counts up with every change: the instance ignores a state that is not newer than the one it has.
    let revision: Int
    let sets: Int
    let additionalWeightKg: Double
    var edgeSizeMm: Int?
    var durationSeconds: Double?
    var repetitions: Int?
    /// When the first and the last set were finished.
    var startedAt: String?
    var lastSetAt: String?
}
