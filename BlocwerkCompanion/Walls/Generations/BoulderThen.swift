import Foundation

/// `GET /api/v1/walls/{w}/boulders/{b}/then`: the boulder's holds as they were at an earlier generation of the wall
/// (the web's "Then" view), spelled like the holds and boulders documents.
struct BoulderThen: Codable, Equatable, Sendable {
    /// The generation the holds are of; nil when the boulder has no older state to show.
    let generation: Int?
    let holds: [HoldsDocumentHold]
    /// The role of each of `holds`.
    let boulderHolds: [BouldersDocumentHold]
    /// How many of the boulder's holds map to no hold of that generation.
    let missingHolds: Int
}
