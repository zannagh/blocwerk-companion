import simd

/// The buffers being drawn into.
struct RasterTarget {
    let width: Int
    let height: Int
    let shaded: Bool
    private var pixels: [UInt32]
    private var inverseDepth: [Float]

    init(width: Int, height: Int, shaded: Bool, background: UInt32) {
        self.width = width
        self.height = height
        self.shaded = shaded
        pixels = shaded ? Array(repeating: background, count: width * height) : []
        inverseDepth = Array(repeating: 0, count: width * height)
    }

    var image: RasterImage {
        RasterImage(
            width: width, height: height, pixels: pixels,
            depth: inverseDepth.map { $0 > 0 ? 1 / $0 : 0 })
    }

    /// Fills one projected triangle (screen x, y, 1/depth per corner).
    mutating func fill(
        _ va: RasterVertex, _ vb: RasterVertex, _ vc: RasterVertex,
        shade: RasterShade, lens: RasterLens, camera: CoverageCamera
    ) {
        let (a, b, c) = (va.screen, vb.screen, vc.screen)
        let area = edge(a, b, c)
        guard abs(area) > 1e-6 else {
            return
        }
        let minX = max(Int(min(a.x, b.x, c.x).rounded(.down)), 0)
        let maxX = min(Int(max(a.x, b.x, c.x).rounded(.up)), width - 1)
        let minY = max(Int(min(a.y, b.y, c.y).rounded(.down)), 0)
        let maxY = min(Int(max(a.y, b.y, c.y).rounded(.up)), height - 1)
        guard minX <= maxX, minY <= maxY else {
            return
        }
        for y in minY...maxY {
            for x in minX...maxX {
                let p = SIMD3<Float>(Float(x) + 0.5, Float(y) + 0.5, 0)
                let w0 = edge(b, c, p) / area
                let w1 = edge(c, a, p) / area
                let w2 = 1 - w0 - w1
                guard w0 >= 0, w1 >= 0, w2 >= 0 else {
                    continue
                }
                let inverse = w0 * a.z + w1 * b.z + w2 * c.z
                let index = y * width + x
                guard inverse > inverseDepth[index] else {
                    continue
                }
                inverseDepth[index] = inverse
                if shaded {
                    if let texture = shade.texture {
                        // Perspective-correct: interpolate uv / depth, then divide.
                        let uv = (va.uv * (w0 * a.z) + vb.uv * (w1 * b.z) + vc.uv * (w2 * c.z)) / inverse
                        pixels[index] = texture.sample(uv)
                    } else {
                        pixels[index] = color(shade, x: p.x, y: p.y, depth: 1 / inverse, lens: lens, camera: camera)
                    }
                }
            }
        }
    }

    private func color(
        _ shade: RasterShade, x: Float, y: Float, depth: Float, lens: RasterLens, camera: CoverageCamera
    ) -> UInt32 {
        var rgb = shade.base
        if let pattern = shade.pattern {
            let local = lens.unproject(x: x, y: y, depth: depth)
            let world = camera.transform * SIMD4<Float>(local, 1)
            rgb *= pattern.brightness(at: SIMD3(world.x, world.y, world.z))
        }
        let clamped = simd_clamp(rgb, .zero, SIMD3(repeating: 1)) * 255
        return 0xFF00_0000 | UInt32(clamped.x) << 16 | UInt32(clamped.y) << 8 | UInt32(clamped.z)
    }

    private func edge(_ a: SIMD3<Float>, _ b: SIMD3<Float>, _ p: SIMD3<Float>) -> Float {
        (b.x - a.x) * (p.y - a.y) - (b.y - a.y) * (p.x - a.x)
    }
}
