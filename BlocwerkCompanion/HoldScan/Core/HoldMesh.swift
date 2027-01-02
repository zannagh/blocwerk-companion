import simd

/// Triangles with the parts a textured model needs.
struct HoldMesh: Equatable, Sendable {
    var positions: [SIMD3<Float>] = []
    var normals: [SIMD3<Float>] = []
    var textureCoordinates: [SIMD2<Float>] = []
    var indices: [UInt32] = []

    var triangleCount: Int { indices.count / 3 }

    /// Width, height and depth of all points.
    var size: SIMD3<Float> {
        guard let first = positions.first else {
            return .zero
        }
        let (low, high) = positions.reduce((first, first)) { (simd_min($0.0, $1), simd_max($0.1, $1)) }
        return high - low
    }

    func corners(ofTriangle index: Int) -> [SIMD3<Float>] {
        (0..<3).map { positions[Int(indices[index * 3 + $0])] }
    }

    func area(ofTriangle index: Int) -> Float {
        let corners = corners(ofTriangle: index)
        return simd_length(simd_cross(corners[1] - corners[0], corners[2] - corners[0])) / 2
    }

    /// In cubic metres, of a closed mesh.
    var volume: Float {
        // From a point of the mesh: from far away the sum would lose its digits.
        let from = positions.first ?? .zero
        return (0..<triangleCount).reduce(0) { sum, triangle in
            let corners = corners(ofTriangle: triangle)
            return sum + simd_dot(corners[0] - from, simd_cross(corners[1] - from, corners[2] - from)) / 6
        }
    }

    /// Adds the triangles of another mesh, with its points.
    mutating func append(_ other: HoldMesh) {
        let first = UInt32(positions.count)
        positions += other.positions
        normals += other.normals
        textureCoordinates += other.textureCoordinates
        indices += other.indices.map { $0 + first }
    }

    /// Without the triangles that have a point that is no number.
    func withoutBrokenTriangles() -> HoldMesh {
        let isSound = { (point: SIMD3<Float>) in point.x.isFinite && point.y.isFinite && point.z.isFinite }
        guard !positions.allSatisfy(isSound) else {
            return self
        }
        return keeping(triangles: (0..<triangleCount).filter { corners(ofTriangle: $0).allSatisfy(isSound) })
    }

    /// Only these triangles, without the points no triangle uses.
    func keeping(triangles: [Int]) -> HoldMesh {
        var result = HoldMesh()
        var newIndex: [UInt32: UInt32] = [:]
        for triangle in triangles {
            for old in indices[(triangle * 3)..<(triangle * 3 + 3)] {
                if let known = newIndex[old] {
                    result.indices.append(known)
                    continue
                }
                let index = UInt32(result.positions.count)
                newIndex[old] = index
                result.positions.append(positions[Int(old)])
                result.normals.append(normals[Int(old)])
                result.textureCoordinates.append(textureCoordinates[Int(old)])
                result.indices.append(index)
            }
        }
        return result
    }
}
