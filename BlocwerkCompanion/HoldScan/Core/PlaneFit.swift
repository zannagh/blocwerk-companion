import simd

/// Finds the wall in a cloud of points: the plane with the most points near it.
enum PlaneFit {
    /// - Parameters:
    ///   - near: a plane the answer has to be close to (from the depth sensor), nil when nothing is known.
    static func wall(
        in points: [SIMD3<Float>], tolerance: Float, near: HoldPlane? = nil, tries: Int = 400
    ) -> HoldPlane? {
        guard points.count >= 30 else {
            return nil
        }
        var random = SeededGenerator(state: 7)
        // Counting on some of the points is enough.
        let step = max(1, points.count / 4000)
        let sample = stride(from: 0, to: points.count, by: step).map { points[$0] }
        var best: HoldPlane?
        var bestCount = 0
        for _ in 0..<tries {
            let corners = (0..<3).map { _ in points[Int.random(in: 0..<points.count, using: &random)] }
            guard let plane = plane(through: corners), isClose(plane, to: near) else {
                continue
            }
            let count = sample.count { abs(plane.height(of: $0)) < tolerance }
            if count > bestCount {
                (best, bestCount) = (plane, count)
            }
        }
        guard var plane = best, bestCount * 10 >= sample.count else {
            return nil
        }
        for _ in 0..<3 {
            plane = leastSquares(points.filter { abs(plane.height(of: $0)) < tolerance }) ?? plane
        }
        return plane
    }

    private static func plane(through corners: [SIMD3<Float>]) -> HoldPlane? {
        let normal = simd_cross(corners[1] - corners[0], corners[2] - corners[0])
        let length = simd_length(normal)
        return length > 1e-8 ? HoldPlane(point: corners[0], normal: normal / length) : nil
    }

    private static func isClose(_ plane: HoldPlane, to other: HoldPlane?) -> Bool {
        guard let other else {
            return true
        }
        return abs(simd_dot(plane.normal, other.normal)) > 0.97 && abs(plane.height(of: other.point)) < 0.02
    }

    private static func leastSquares(_ points: [SIMD3<Float>]) -> HoldPlane? {
        guard points.count >= 3 else {
            return nil
        }
        let middle = points.reduce(SIMD3<Double>.zero) { $0 + SIMD3<Double>($1) } / Double(points.count)
        var spread = simd_double3x3()
        for point in points {
            let d = SIMD3<Double>(point) - middle
            spread += simd_double3x3(d * d.x, d * d.y, d * d.z)
        }
        let trace = spread[0][0] + spread[1][1] + spread[2][2]
        guard trace > 0 else {
            return nil
        }
        // The normal is the direction of the least spread, so of the most in what is left of the trace.
        let turned = simd_double3x3(diagonal: SIMD3(repeating: trace)) - spread
        let vector = DominantVector.of(simd_double4x4(
            SIMD4(turned[0], 0), SIMD4(turned[1], 0), SIMD4(turned[2], 0), .zero))
        let normal = simd_normalize(SIMD3(vector.x, vector.y, vector.z))
        return HoldPlane(point: SIMD3<Float>(middle), normal: SIMD3<Float>(normal))
    }
}
