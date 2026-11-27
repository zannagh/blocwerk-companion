import simd

extension SurfaceTriangle {
    /// Splits the triangle into equal pieces no longer than `spacing`, like the small
    /// triangles of an ARKit mesh.
    func split(spacing: Float) -> [SurfaceTriangle] {
        let longest = max(simd_distance(a, b), simd_distance(b, c), simd_distance(c, a))
        let steps = max(Int((longest / spacing).rounded(.up)), 1)
        let s = Float(steps)
        func point(_ i: Int, _ j: Int) -> SIMD3<Float> {
            a + (b - a) * (Float(i) / s) + (c - a) * (Float(j) / s)
        }
        var pieces: [SurfaceTriangle] = []
        pieces.reserveCapacity(steps * steps)
        for i in 0..<steps {
            for j in 0..<(steps - i) {
                pieces.append(SurfaceTriangle(a: point(i, j), b: point(i + 1, j), c: point(i, j + 1)))
                if j < steps - i - 1 {
                    pieces.append(SurfaceTriangle(a: point(i + 1, j), b: point(i + 1, j + 1), c: point(i, j + 1)))
                }
            }
        }
        return pieces
    }
}
