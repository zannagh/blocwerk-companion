import Foundation

/// A stretch of a surface's outline and what ends the surface there.
struct ScanProposalEdge: Decodable, Equatable, Sendable {
    let facet: String
    /// One end in the front view, [x, z].
    let fromMm: [Double]
    let toMm: [Double]
    /// `fold`, `plainSurface`, `depthJump` or `coverageEnd`.
    let kind: String
    /// False where the scan stops: the wall may go on there.
    let sure: Bool
    let neighbour: String?
}
