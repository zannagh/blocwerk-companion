import simd

/// Cuts away what is on the wrong side of a plane. Triangles across it are cut exactly, so the rim is straight.
struct PlaneCutter {
    private let heights: [Float]
    private var mesh: HoldMesh
    private var indices: [UInt32] = []
    private var crossings: [UInt64: UInt32] = [:]

    /// Keeps the points where `height` is positive.
    static func cut(_ mesh: HoldMesh, height: (SIMD3<Float>) -> Float) -> HoldMesh {
        var cutter = PlaneCutter(mesh: mesh, heights: mesh.positions.map(height))
        for triangle in 0..<mesh.triangleCount {
            cutter.add(Array(mesh.indices[(triangle * 3)..<(triangle * 3 + 3)]))
        }
        cutter.mesh.indices = cutter.indices
        return cutter.mesh.keeping(triangles: Array(0..<cutter.mesh.triangleCount))
    }

    private init(mesh: HoldMesh, heights: [Float]) {
        self.mesh = mesh
        self.heights = heights
    }

    private mutating func add(_ corners: [UInt32]) {
        var kept: [UInt32] = []
        for (index, corner) in corners.enumerated() {
            let next = corners[(index + 1) % 3]
            let isIn = heights[Int(corner)] > 0
            if isIn {
                kept.append(corner)
            }
            if isIn != (heights[Int(next)] > 0) {
                kept.append(crossing(corner, next))
            }
        }
        guard kept.count >= 3 else {
            return
        }
        for index in 1..<(kept.count - 1) {
            indices += [kept[0], kept[index], kept[index + 1]]
        }
    }

    /// The point where an edge meets the plane, one for both triangles of the edge.
    private mutating func crossing(_ first: UInt32, _ second: UInt32) -> UInt32 {
        let low = min(first, second)
        let high = max(first, second)
        let key = UInt64(low) << 32 | UInt64(high)
        if let known = crossings[key] {
            return known
        }
        let (i, j) = (Int(low), Int(high))
        let part = heights[i] / (heights[i] - heights[j])
        let normal = simd_mix(mesh.normals[i], mesh.normals[j], SIMD3(repeating: part))
        let index = UInt32(mesh.positions.count)
        mesh.positions.append(simd_mix(mesh.positions[i], mesh.positions[j], SIMD3(repeating: part)))
        mesh.normals.append(simd_length(normal) > 0 ? simd_normalize(normal) : mesh.normals[i])
        mesh.textureCoordinates.append(
            simd_mix(mesh.textureCoordinates[i], mesh.textureCoordinates[j], SIMD2(repeating: part)))
        crossings[key] = index
        return index
    }
}
