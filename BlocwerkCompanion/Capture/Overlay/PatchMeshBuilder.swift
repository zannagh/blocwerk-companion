import RealityKit
import simd

/// One flat square per patch, lifted a little off the surface, for one colour.
enum PatchMeshBuilder {
    static let halfSize: Float = 0.045
    static let lift: Float = 0.015

    static func descriptor(for patches: [CoveragePatch], wallRight: SIMD3<Float>) -> MeshDescriptor? {
        guard !patches.isEmpty else {
            return nil
        }
        var positions: [SIMD3<Float>] = []
        var normals: [SIMD3<Float>] = []
        var indices: [UInt32] = []
        positions.reserveCapacity(patches.count * 4)
        for patch in patches {
            let (right, up) = ViewClassifier.tangents(of: patch.normal, wallRight: wallRight)
            let centre = patch.centre + patch.normal * lift
            let base = UInt32(positions.count)
            for (x, y) in [(-1, -1), (1, -1), (1, 1), (-1, 1)] as [(Float, Float)] {
                positions.append(centre + right * (x * halfSize) + up * (y * halfSize))
                normals.append(patch.normal)
            }
            indices.append(contentsOf: [base, base + 1, base + 2, base, base + 2, base + 3])
        }
        var descriptor = MeshDescriptor(name: "patches")
        descriptor.positions = MeshBuffers.Positions(positions)
        descriptor.normals = MeshBuffers.Normals(normals)
        descriptor.primitives = .triangles(indices)
        return descriptor
    }
}
