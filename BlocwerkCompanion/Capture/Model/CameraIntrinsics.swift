import simd

struct CameraIntrinsics: Codable, Equatable, Sendable {
    var fx: Float
    var fy: Float
    var cx: Float
    var cy: Float
    /// Size of the image these values refer to.
    var width: Int
    var height: Int
}

extension CameraIntrinsics {
    init(matrix: simd_float3x3, width: Int, height: Int) {
        self.init(
            fx: matrix.columns.0.x, fy: matrix.columns.1.y,
            cx: matrix.columns.2.x, cy: matrix.columns.2.y,
            width: width, height: height)
    }
}
