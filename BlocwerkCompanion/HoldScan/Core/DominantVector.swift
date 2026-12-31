import simd

enum DominantVector {
    /// The eigenvector of the largest eigenvalue of a symmetric matrix without negative eigenvalues. Squaring the
    /// matrix again and again leaves only that direction.
    static func of(_ matrix: simd_double4x4) -> SIMD4<Double> {
        var power = matrix
        for _ in 0..<40 {
            let size = columns(power).map { simd_length($0) }.max() ?? 0
            guard size > 0 else {
                break
            }
            power = (1 / size) * power
            power = power * power
        }
        let longest = columns(power).max { simd_length($0) < simd_length($1) } ?? .zero
        return simd_length(longest) > 0 ? simd_normalize(longest) : [0, 0, 0, 1]
    }

    private static func columns(_ matrix: simd_double4x4) -> [SIMD4<Double>] {
        [matrix.columns.0, matrix.columns.1, matrix.columns.2, matrix.columns.3]
    }
}
