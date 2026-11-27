import simd

/// The vertices of one colour's patch squares, worked out away from the main thread.
struct PatchGeometry: Sendable {
    static let halfSize: Float = 0.045
    static let lift: Float = 0.015

    var status: CoverageStatus
    var positions: [SIMD3<Float>] = []
    var normals: [SIMD3<Float>] = []
    var indices: [UInt32] = []

    /// One flat square per patch, lifted a little off the surface; one entry per colour present.
    static func make(from patches: [ColoredPatch], wallRight: SIMD3<Float>) -> [PatchGeometry] {
        var groups = Dictionary(uniqueKeysWithValues: CoverageStatus.allCases.map { ($0, PatchGeometry(status: $0)) })
        for item in patches {
            groups[item.status]?.add(item.patch, wallRight: wallRight)
        }
        return CoverageStatus.allCases.compactMap { groups[$0] }.filter { !$0.indices.isEmpty }
    }

    private mutating func add(_ patch: CoveragePatch, wallRight: SIMD3<Float>) {
        let (right, up) = ViewClassifier.tangents(of: patch.normal, wallRight: wallRight)
        let centre = patch.centre + patch.normal * Self.lift
        let base = UInt32(positions.count)
        for (x, y) in [(-1, -1), (1, -1), (1, 1), (-1, 1)] as [(Float, Float)] {
            positions.append(centre + right * (x * Self.halfSize) + up * (y * Self.halfSize))
            normals.append(patch.normal)
        }
        indices.append(contentsOf: [base, base + 1, base + 2, base, base + 2, base + 3])
    }
}
