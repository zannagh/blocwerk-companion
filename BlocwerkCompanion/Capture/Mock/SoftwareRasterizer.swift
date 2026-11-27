import simd

/// Draws the synthetic wall from a camera: a z-buffer rasteriser with flat shading, plus the
/// plywood's T-nut grid. Deterministic; used for the mock video, its depth maps and occlusion.
struct SoftwareRasterizer {
    static let near: Float = 0.05
    static let background: UInt32 = 0xFF4A_4F57
    private static let light = simd_normalize(SIMD3<Float>(0.3, 0.8, 0.6))

    let triangles: [ColoredTriangle]
    var textures: [ModelTexture] = []

    /// Renders at `width` × `height`, keeping the camera's horizontal field of view. Another
    /// aspect ratio adds or cuts rows top and bottom, like ARKit's 4:3 depth for 16:9 video.
    /// - Parameter shaded: false renders depth only, which is much cheaper.
    func render(camera: CoverageCamera, width: Int, height: Int, shaded: Bool) -> RasterImage {
        let lens = RasterLens(camera.intrinsics, width: width, height: height)
        var target = RasterTarget(width: width, height: height, shaded: shaded, background: Self.background)
        let view = camera.transform.inverse
        for item in triangles {
            let uvs = item.texture.map { [$0.a, $0.b, $0.c] } ?? [.zero, .zero, .zero]
            let corners = zip([item.triangle.a, item.triangle.b, item.triangle.c], uvs).map { point, uv in
                let local = view * SIMD4<Float>(point, 1)
                return ClipVertex(position: SIMD3(local.x, local.y, local.z), uv: uv)
            }
            let polygon = clip(corners)
            guard polygon.count >= 3 else {
                continue
            }
            var shade = shaded ? Self.shade(item) : RasterShade(base: .zero, pattern: nil)
            if shaded, let ref = item.texture, ref.index < textures.count {
                shade.texture = textures[ref.index]
            }
            let projected = polygon.map { RasterVertex(screen: lens.project($0.position), uv: $0.uv) }
            for index in 1..<(projected.count - 1) {
                target.fill(projected[0], projected[index], projected[index + 1], shade: shade, lens: lens, camera: camera)
            }
        }
        return target.image
    }

    /// Sutherland–Hodgman against the near plane.
    private func clip(_ corners: [ClipVertex]) -> [ClipVertex] {
        var result: [ClipVertex] = []
        for index in corners.indices {
            let current = corners[index]
            let next = corners[(index + 1) % corners.count]
            if current.isInFront(of: Self.near) {
                result.append(current)
            }
            if current.isInFront(of: Self.near) != next.isInFront(of: Self.near) {
                result.append(current.crossing(to: next, near: Self.near))
            }
        }
        return result
    }

    private static func shade(_ item: ColoredTriangle) -> RasterShade {
        let normal = item.triangle.normal
        let lambert = max(simd_dot(normal, light), 0)
        let base = item.color * (0.45 + 0.55 * lambert)
        guard item.isPlywood else {
            return RasterShade(base: base, pattern: nil)
        }
        let axes = ViewClassifier.tangents(of: normal)
        return RasterShade(base: base, pattern: PlywoodPattern(right: axes.0, up: axes.1))
    }
}
