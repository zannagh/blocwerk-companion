import simd

/// A triangle mesh in world coordinates, as it is saved into the package.
struct MeshSnapshot: Equatable, Sendable {
    var vertices: [SIMD3<Float>] = []
    /// Three vertex indices per face.
    var indices: [UInt32] = []
    /// One ARMeshClassification raw value per face (0 = none).
    var classifications: [UInt8] = []
    var worldFrame = 0

    var faceCount: Int {
        indices.count / 3
    }

    /// Appends another mesh; its indices are shifted to follow the vertices already here.
    mutating func append(vertices more: [SIMD3<Float>], indices moreIndices: [UInt32], classifications moreClasses: [UInt8]) {
        let offset = UInt32(vertices.count)
        vertices.append(contentsOf: more)
        indices.append(contentsOf: moreIndices.map { $0 + offset })
        let faces = moreIndices.count / 3
        classifications.append(contentsOf: moreClasses.count == faces ? moreClasses : Array(repeating: 0, count: faces))
    }

    /// Both meshes in one, for example the mesh from before a pause and the rebuilt one.
    func merged(with other: MeshSnapshot) -> MeshSnapshot {
        var merged = self
        merged.append(vertices: other.vertices, indices: other.indices, classifications: other.classifications)
        return merged
    }

    var triangles: [SurfaceTriangle] {
        stride(from: 0, to: indices.count - 2, by: 3).map {
            SurfaceTriangle(
                a: vertices[Int(indices[$0])], b: vertices[Int(indices[$0 + 1])], c: vertices[Int(indices[$0 + 2])])
        }
    }
}
