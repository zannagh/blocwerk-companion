import simd

enum ViewCentre {
    /// Where the cameras look: the point nearest to all lines of sight. Cameras look along their -z.
    static func of(_ poses: [simd_float4x4]) -> SIMD3<Float>? {
        guard poses.count >= 3 else {
            return nil
        }
        var left = simd_double3x3()
        var right = SIMD3<Double>.zero
        for pose in poses {
            let back = SIMD3<Double>(SIMD3<Float>(pose.columns.2.x, pose.columns.2.y, pose.columns.2.z))
            let place = SIMD3<Double>(SIMD3<Float>(pose.columns.3.x, pose.columns.3.y, pose.columns.3.z))
            let line = simd_normalize(back)
            let across = matrix_identity_double3x3 - simd_double3x3(line * line.x, line * line.y, line * line.z)
            left += across
            right += across * place
        }
        // All looking the same way: the lines do not cross.
        guard abs(left.determinant) > 1e-3 * Double(poses.count) else {
            return nil
        }
        return SIMD3<Float>(left.inverse * right)
    }
}
