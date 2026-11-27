import Foundation

/// What the coverage helper needs from one camera frame.
struct CoverageFrame: Sendable {
    var camera: CoverageCamera
    var timestamp: TimeInterval
    /// Nil when the frame has no depth; then every projected patch counts as seen.
    var depth: DepthMapVisibility?
    var exposureDuration: Double
    var ambientIntensity: Double?
}
