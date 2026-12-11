import Foundation

/// A confirmed version of a training photo's labels, and what the administrator decided.
struct TrainingVersion: Codable, Hashable, Identifiable, Sendable {
    let id: UUID
    let version: Int
    let confirmedAt: Date
    let approved: Bool
    let rejected: Bool
    let withdrawn: Bool

    /// The decision as the web's versions panel words it.
    var status: String {
        withdrawn ? "withdrawn" : approved ? "approved for training" : rejected ? "not used for training" : "waiting for an administrator"
    }
}
