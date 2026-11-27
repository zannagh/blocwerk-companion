import simd

/// A triangle corner in camera space during clipping.
struct ClipVertex {
    var position: SIMD3<Float>

    /// In front of the near plane (the camera looks down -Z).
    func isInFront(of near: Float) -> Bool {
        position.z <= -near
    }

    func crossing(to other: ClipVertex, near: Float) -> ClipVertex {
        let t = (-near - position.z) / (other.position.z - position.z)
        return ClipVertex(position: position + (other.position - position) * t)
    }
}
