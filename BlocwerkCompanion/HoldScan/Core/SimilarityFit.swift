import simd

/// The scale, turn and shift that bring one set of points onto another (Horn, 1987). It carries the box from the
/// phone's world into the world of the computed model, which has its own origin and may have its own scale.
struct SimilarityFit: Equatable, Sendable {
    var scale: Float
    var rotation: simd_quatf
    var translation: SIMD3<Float>
    /// What is left between the points after the fit, in the units of the source (metres).
    var error: Float = 0

    func apply(_ point: SIMD3<Float>) -> SIMD3<Float> {
        scale * rotation.act(point) + translation
    }

    /// From the target back to the source.
    func undo(_ point: SIMD3<Float>) -> SIMD3<Float> {
        rotation.inverse.act(point - translation) / scale
    }

    func error(of pair: PointPair) -> Float {
        simd_length(undo(pair.to) - pair.from)
    }

    /// Nil with fewer than four points, or when they do not spread.
    static func fit(_ pairs: [PointPair]) -> SimilarityFit? {
        guard pairs.count >= 4 else {
            return nil
        }
        let from = pairs.map { SIMD3<Double>($0.from) }
        let to = pairs.map { SIMD3<Double>($0.to) }
        let fromMiddle = middle(of: from)
        let toMiddle = middle(of: to)
        let source = from.map { $0 - fromMiddle }
        let target = to.map { $0 - toMiddle }
        let spread = source.reduce(0) { $0 + simd_length_squared($1) }
        let targetSpread = target.reduce(0) { $0 + simd_length_squared($1) }
        guard spread > 1e-9, targetSpread > 1e-9 else {
            return nil
        }
        let turn = rotation(source, target)
        let scale = (targetSpread / spread).squareRoot()
        var fit = SimilarityFit(
            scale: Float(scale), rotation: simd_quatf(vector: SIMD4<Float>(turn.vector)),
            translation: SIMD3<Float>(toMiddle - scale * turn.act(fromMiddle)))
        let squares = pairs.reduce(Float(0)) { sum, pair in
            let error = fit.error(of: pair)
            return sum + error * error
        }
        fit.error = (squares / Float(pairs.count)).squareRoot()
        return fit
    }

    /// A few pictures can be placed wrongly: fits again without those far off the fit before.
    static func robustFit(_ pairs: [PointPair]) -> SimilarityFit? {
        guard var best = fit(pairs) else {
            return nil
        }
        for _ in 0..<5 {
            let errors = pairs.map { best.error(of: $0) }
            let limit = max(errors.sorted()[errors.count / 2] * 2.5, 0.002)
            let kept = zip(pairs, errors).filter { $0.1 <= limit }.map(\.0)
            guard kept.count >= max(4, pairs.count / 2), let next = fit(kept) else {
                break
            }
            best = next
        }
        return best
    }

    private static func middle(of points: [SIMD3<Double>]) -> SIMD3<Double> {
        points.reduce(.zero, +) / Double(points.count)
    }

    private static func rotation(_ source: [SIMD3<Double>], _ target: [SIMD3<Double>]) -> simd_quatd {
        // sums[t][s]: the sum of source part s times target part t.
        var sums = simd_double3x3()
        for (a, b) in zip(source, target) {
            sums += simd_double3x3(a * b.x, a * b.y, a * b.z)
        }
        let (xx, yx, zx) = (sums[0][0], sums[0][1], sums[0][2])
        let (xy, yy, zy) = (sums[1][0], sums[1][1], sums[1][2])
        let (xz, yz, zz) = (sums[2][0], sums[2][1], sums[2][2])
        var horn = simd_double4x4(
            [xx + yy + zz, yz - zy, zx - xz, xy - yx],
            [yz - zy, xx - yy - zz, xy + yx, zx + xz],
            [zx - xz, xy + yx, yy - xx - zz, yz + zy],
            [xy - yx, zx + xz, yz + zy, zz - xx - yy])
        // Makes all eigenvalues positive without changing their order.
        let size = (0..<4).map { simd_length(horn[$0]) }.reduce(0, +)
        horn += simd_double4x4(diagonal: SIMD4(repeating: size))
        let q = DominantVector.of(horn)
        return simd_quatd(ix: q.y, iy: q.z, iz: q.w, r: q.x)
    }
}
