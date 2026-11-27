import simd

/// Adds quads and hold-like bumps to a list of triangles.
struct SyntheticWallBuilder {
    private(set) var triangles: [ColoredTriangle] = []

    /// Corners counter-clockwise seen from the side the surface faces.
    mutating func quad(
        _ a: SIMD3<Float>, _ b: SIMD3<Float>, _ c: SIMD3<Float>, _ d: SIMD3<Float>,
        color: SIMD3<Float>, isPlywood: Bool = false, isWall: Bool = true
    ) {
        for (p, q, r) in [(a, b, c), (a, c, d)] {
            triangles.append(ColoredTriangle(
                triangle: SurfaceTriangle(a: p, b: q, c: r), color: color,
                isPlywood: isPlywood, isWall: isWall))
        }
    }

    /// A hold: a truncated pyramid standing on a surface.
    /// - Parameters:
    ///   - centre: on the surface.
    ///   - right, up, normal: the surface's axes.
    mutating func hold(
        at centre: SIMD3<Float>, right: SIMD3<Float>, up: SIMD3<Float>, normal: SIMD3<Float>,
        size: SIMD2<Float>, depth: Float, color: SIMD3<Float>
    ) {
        func corner(_ x: Float, _ y: Float, _ z: Float, _ scale: Float) -> SIMD3<Float> {
            centre + right * (x * size.x * scale / 2) + up * (y * size.y * scale / 2) + normal * z
        }
        let signs: [(Float, Float)] = [(-1, -1), (1, -1), (1, 1), (-1, 1)]
        let base = signs.map { corner($0.0, $0.1, 0, 1) }
        let top = signs.map { corner($0.0, $0.1, depth, 0.55) }
        quad(top[0], top[1], top[2], top[3], color: color)
        for index in 0..<4 {
            let next = (index + 1) % 4
            quad(base[index], base[next], top[next], top[index], color: color * 0.85)
        }
    }
}
