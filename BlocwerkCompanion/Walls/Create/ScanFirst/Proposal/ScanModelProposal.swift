import Foundation

/// A wall's first 3D model as its scan proposed it (`GET /api/v1/walls/{w}/scans/{s}/proposed-model`). Lengths are mm in
/// the model's front view: x along the main wall from its left edge, z up from its bottom edge.
struct ScanModelProposal: Decodable, Equatable, Sendable {
    let scanId: UUID
    let jobId: UUID
    let modelId: UUID
    let widthMm: Double
    let heightMm: Double
    /// The main surface's measured tilt from vertical, 0 to 90: what confirming keeps unless it is changed.
    let angleDeg: Int
    /// The surfaces that are part of the wall, the main one first.
    let facets: [ScanProposalFacet]
    /// Surfaces the scan is not sure belong to the wall; confirming keeps only those named.
    let unsure: [ScanProposalFacet]
    /// What ends each surface's outline; one with `sure` false is where the scan stops.
    let edges: [ScanProposalEdge]
    /// Plain lines about doubts in the scan.
    let warnings: [String]
}
