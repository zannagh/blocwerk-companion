import simd

/// A made-up wall (z = 0) with one hold in the middle and two neighbours, as distances. In metres.
enum SyntheticWallScene {
    /// The hold: a jug of about 16 x 10 x 7 cm with a hollow on top.
    static func hold(_ p: SIMD3<Float>) -> Float {
        let body = ellipsoid(p - [0, 0, 0.012], [0.08, 0.05, 0.058])
        let lip = ellipsoid(p - [0.03, -0.02, 0.03], [0.045, 0.035, 0.045])
        let hollow = ellipsoid(p - [-0.005, 0.045, 0.045], [0.05, 0.024, 0.03])
        return max(blend(body, lip, 0.015), -hollow)
    }

    static func neighbours(_ p: SIMD3<Float>) -> Float {
        min(ellipsoid(p - [0.17, 0.05, 0.005], [0.05, 0.07, 0.05]), ellipsoid(p - [-0.15, -0.10, 0.005], [0.04, 0.045, 0.035]))
    }

    static func distance(_ p: SIMD3<Float>) -> Float {
        min(p.z, hold(p), neighbours(p))
    }

    static func normal(_ p: SIMD3<Float>) -> SIMD3<Float> {
        let e: Float = 0.0004
        return simd_normalize([
            distance(p + [e, 0, 0]) - distance(p - [e, 0, 0]),
            distance(p + [0, e, 0]) - distance(p - [0, e, 0]),
            distance(p + [0, 0, e]) - distance(p - [0, 0, e]),
        ])
    }

    /// Speckled colours, as on wood and on a used hold.
    static func colour(_ p: SIMD3<Float>) -> SIMD3<Float> {
        let grain = noise(p * 60) * 0.5 + noise(p * 220) * 0.3 + noise(p * 700) * 0.2
        let base: SIMD3<Float> = if hold(p) < 0.0008 {
            [0.85, 0.45, 0.15]
        } else if neighbours(p) < 0.0008 {
            [0.2, 0.45, 0.8]
        } else {
            [0.75, 0.62, 0.45]
        }
        return base * (0.35 + 0.9 * grain)
    }

    private static func ellipsoid(_ p: SIMD3<Float>, _ r: SIMD3<Float>) -> Float {
        let k0 = simd_length(p / r)
        let k1 = simd_length(p / (r * r))
        return k1 > 0 ? k0 * (k0 - 1) / k1 : -r.min()
    }

    private static func blend(_ a: Float, _ b: Float, _ k: Float) -> Float {
        let h = simd_clamp(0.5 + 0.5 * (b - a) / k, 0, 1)
        return simd_mix(b, a, h) - k * h * (1 - h)
    }

    private static func noise(_ p: SIMD3<Float>) -> Float {
        let cell = p.rounded(.down)
        let part = p - cell
        let f = part * part * (3 - 2 * part)
        let base = SIMD3<Int32>(cell)
        func corner(_ x: Int32, _ y: Int32, _ z: Int32) -> Float {
            hash(base &+ SIMD3(x, y, z))
        }
        let near = simd_mix(simd_mix(corner(0, 0, 0), corner(1, 0, 0), f.x), simd_mix(corner(0, 1, 0), corner(1, 1, 0), f.x), f.y)
        let far = simd_mix(simd_mix(corner(0, 0, 1), corner(1, 0, 1), f.x), simd_mix(corner(0, 1, 1), corner(1, 1, 1), f.x), f.y)
        return simd_mix(near, far, f.z)
    }

    private static func hash(_ p: SIMD3<Int32>) -> Float {
        var h = UInt32(bitPattern: p.x) &* 374_761_393 &+ UInt32(bitPattern: p.y) &* 668_265_263
        h = h &+ UInt32(bitPattern: p.z) &* 2_147_483_647
        h = (h ^ (h >> 13)) &* 1_274_126_177
        return Float((h ^ (h >> 16)) & 0xFFFF) / 65_535
    }
}
