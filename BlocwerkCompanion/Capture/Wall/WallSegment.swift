import simd

/// One planar part of the wall: a panel, an overhang, a side wall, with the holds and volumes
/// on it.
struct WallSegment: Equatable, Sendable {
    var id: Int
    var kind: WallSurfaceKind
    /// Area-weighted mean normal, unit length.
    var normal: SIMD3<Float>
    var centre: SIMD3<Float>
    /// Square metres, holds and volumes included.
    var area: Float
}
