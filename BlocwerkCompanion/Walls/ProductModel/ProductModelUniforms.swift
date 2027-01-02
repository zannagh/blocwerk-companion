import simd

/// What the shader reads; laid out as `ProductUniforms` in the shader.
struct ProductModelUniforms {
    var viewProjection: simd_float4x4
    var center: SIMD4<Float>
    var eye: SIMD4<Float>
    var sun: SIMD4<Float>
    var color: SIMD4<Float>
    var has: SIMD4<Float>

    /// The camera and the sun for one view: 35 degrees, looking at the middle of the hold, further off where the view is
    /// narrow so the sides are not cut.
    init(mesh: ProductModelMesh, orbit: ProductModelOrbit, aspect: Float) {
        let length = simd_length(mesh.size) / 2
        let radius = length > 0 ? length : 1
        let eye = orbit.eye(radius: radius)
        let back = simd_normalize(eye)
        let right = simd_normalize(simd_cross([0, 1, 0], back))
        let up = simd_cross(back, right)
        let view = simd_float4x4(rows: [
            SIMD4(right, -simd_dot(right, eye)), SIMD4(up, -simd_dot(up, eye)), SIMD4(back, -simd_dot(back, eye)),
            [0, 0, 0, 1]
        ])
        let focal = min(1, aspect) / tan(35 * .pi / 360)
        let (near, far) = (radius / 100, radius * 100)
        let projection = simd_float4x4(rows: [
            [focal / aspect, 0, 0, 0], [0, focal, 0, 0], [0, 0, far / (near - far), near * far / (near - far)],
            [0, 0, -1, 0]
        ])
        viewProjection = projection * view
        center = SIMD4((mesh.low + mesh.high) / 2, 0)
        self.eye = SIMD4(eye, 0)
        // The website's sun hangs on the camera at (0.5, 1, 1) and shines at the middle.
        sun = SIMD4(simd_normalize(eye + 0.5 * right + up + back), 0)
        color = mesh.color
        has = [mesh.picture == nil ? 0 : 1, mesh.normals.isEmpty ? 0 : 1, 0, 0]
    }
}
