import Foundation

/// What the stage tracker looks at for one frame while recording.
struct StageInput: Sendable {
    var timestamp: TimeInterval
    var cameraPosition: SIMD3<Float>
    /// Median distance to the wall in the middle of the image; nil when no wall is in view.
    var distance: Float?
    var summary: CoverageSummary
    /// Square metres of special areas (side walls, recesses, overhang undersides) not yet green.
    var specialWeakArea: Float
}
