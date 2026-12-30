import Foundation

/// A confirmed version of a training photo's labels, and what the administrator decided.
struct TrainingVersion: Codable, Hashable, Identifiable, Sendable {
    let id: UUID
    let version: Int
    let confirmedAt: Date
    let approved: Bool
    let rejected: Bool
    let withdrawn: Bool
    /// Why it is not used; nil when none was given, and from an instance before contract 1.7.
    var reason: String? = nil

    /// The decision as the web's versions panel words it, among the photo's versions.
    func status(among versions: [TrainingVersion]) -> String {
        if withdrawn {
            return "withdrawn"
        }
        if approved {
            return "approved for training"
        }
        if rejected {
            return "not used for training"
        }
        // Nobody decides on one that a later one took the place of.
        return versions.contains { $0.version > version && !$0.withdrawn }
            ? "replaced by a newer version" : "waiting for an administrator"
    }

    var reasonText: String? {
        rejected ? TrainingReason.text(reason) : nil
    }
}
