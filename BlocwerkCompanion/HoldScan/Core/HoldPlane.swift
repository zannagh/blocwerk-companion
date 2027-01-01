import simd

/// The wall behind a hold, in metres. The normal points away from the wall.
struct HoldPlane: Codable, Equatable, Sendable {
    var point: SIMD3<Float>
    var normal: SIMD3<Float>

    func height(of position: SIMD3<Float>) -> Float {
        simd_dot(position - point, normal)
    }

    func projected(_ position: SIMD3<Float>) -> SIMD3<Float> {
        position - normal * height(of: position)
    }

    /// The same plane with its normal on the side of `position`.
    func facing(_ position: SIMD3<Float>) -> HoldPlane {
        height(of: position) < 0 ? HoldPlane(point: point, normal: -normal) : self
    }

    /// The same plane with its normal on the side `direction` points to.
    func turned(along direction: SIMD3<Float>) -> HoldPlane {
        simd_dot(normal, direction) < 0 ? HoldPlane(point: point, normal: -normal) : self
    }
}
