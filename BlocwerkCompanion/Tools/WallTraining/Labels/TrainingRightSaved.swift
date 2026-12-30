import Foundation

/// `PUT …/holds/{holdId}/right`: the stamp for the next save, and the holds still unchecked. `unchecked` is nil where the
/// labels were saved from another page right after.
struct TrainingRightSaved: Codable, Hashable, Sendable {
    let stamp: Int
    let unchecked: [UUID]?
}
