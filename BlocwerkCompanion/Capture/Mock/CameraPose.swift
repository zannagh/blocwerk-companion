import simd

enum CameraPose {
    /// Camera-to-world for a camera at `position` looking at `target`, upright (ARKit axes:
    /// x right, y up, looking down -Z).
    static func lookAt(from position: SIMD3<Float>, to target: SIMD3<Float>) -> simd_float4x4 {
        let back = simd_normalize(position - target)
        var right = simd_cross(SIMD3<Float>(0, 1, 0), back)
        right = simd_length(right) > 1e-5 ? simd_normalize(right) : SIMD3<Float>(1, 0, 0)
        let up = simd_cross(back, right)
        return simd_float4x4(columns: (
            SIMD4(right, 0), SIMD4(up, 0), SIMD4(back, 0), SIMD4(position, 1)))
    }
}
