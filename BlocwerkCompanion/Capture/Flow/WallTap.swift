import simd

/// A tap on the camera view, turned into world space. It picks the reference surface.
struct WallTap: Equatable, Sendable {
    /// The surface point under the tap, if one was found.
    var hit: SIMD3<Float>?
    var ray: Ray
    var camera: SIMD3<Float>
}
