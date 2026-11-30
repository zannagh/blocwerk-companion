import simd

/// The part of the wall the hint points at: its place, what it lacks and where to draw the
/// marker.
struct HintTarget: Equatable, Sendable {
    var segment: Int
    var kind: WallSurfaceKind
    var need: HintNeed
    /// Area-weighted centre of the weak cells, in world space.
    var centre: SIMD3<Float>
    /// Unit length, out of the wall there.
    var normal: SIMD3<Float>
    /// Square metres still needing it there.
    var area: Float
    /// Most of it is in a recess (no room to step back).
    var isConfined = false
}
