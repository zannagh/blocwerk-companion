import simd

/// A fixed set of holds on the synthetic wall, the same every run.
enum SyntheticHolds {
    private static let colors: [SIMD3<Float>] = [
        [0.85, 0.15, 0.15], [0.12, 0.35, 0.85], [0.95, 0.8, 0.1], [0.15, 0.65, 0.25],
        [0.55, 0.2, 0.7], [0.95, 0.5, 0.1], [0.1, 0.1, 0.1],
    ]

    /// Positions along the wall and up from the floor, in metres.
    private static let vertical: [SIMD2<Float>] = [
        [-1.6, 0.5], [-1.1, 1.1], [-1.5, 1.8], [-0.7, 2.4], [-0.3, 0.8], [0.1, 1.6],
        [-1.0, 2.7], [0.3, 2.5], [1.0, 0.4], [1.6, 0.9],
    ]

    /// Positions along the wall and along the overhang panel from its lower edge.
    private static let overhang: [SIMD2<Float>] = [[0.9, 0.4], [1.5, 0.8], [1.1, 1.4], [1.7, 1.8]]

    static func add(to builder: inout SyntheticWallBuilder, overhangLean: Float) {
        let right = SIMD3<Float>(1, 0, 0)
        for (index, spot) in vertical.enumerated() {
            builder.hold(
                at: [spot.x, spot.y, -2], right: right, up: [0, 1, 0], normal: [0, 0, 1],
                size: [0.14, 0.1], depth: 0.045, color: colors[index % colors.count])
        }
        let rise = 3 - SyntheticWall.overhangStart
        let up = simd_normalize(SIMD3<Float>(0, rise, overhangLean))
        let normal = simd_cross(right, up)
        for (index, spot) in overhang.enumerated() {
            let centre = SIMD3<Float>(spot.x, SyntheticWall.overhangStart, -2) + up * spot.y
            builder.hold(
                at: centre, right: right, up: up, normal: normal,
                size: [0.16, 0.11], depth: 0.05, color: colors[(index + 3) % colors.count])
        }
    }
}
