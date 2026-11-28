/// Turns a mesh into coverage samples, leaving out what ARKit calls floor.
enum MeshSurface {
    /// ARMeshClassification raw values that are never wall. Ceiling (3) stays: ARKit gives that
    /// class to roofs and the undersides of volumes.
    static let excludedClasses: Set<UInt8> = [2]

    static func samples(of mesh: MeshSnapshot) -> [SurfaceSample] {
        var samples: [SurfaceSample] = []
        samples.reserveCapacity(mesh.faceCount)
        for (index, triangle) in mesh.triangles.enumerated() {
            if index < mesh.classifications.count, excludedClasses.contains(mesh.classifications[index]) {
                continue
            }
            samples.append(contentsOf: triangle.samples(spacing: CoverageRules.surfelSize / 2))
        }
        return samples
    }
}

extension MeshSurface {
    /// The mesh's triangles without the floor.
    static func triangles(of mesh: MeshSnapshot) -> [SurfaceTriangle] {
        mesh.triangles.enumerated().compactMap { index, triangle in
            index < mesh.classifications.count && excludedClasses.contains(mesh.classifications[index])
                ? nil : triangle
        }
    }
}

extension MeshSurface {
    /// ARMeshClassification raw values of surface that does not move: wall and ceiling.
    static let staticClasses: Set<UInt8> = [1, 3]

    /// The surfel cells that hold static surface.
    static func staticKeys(of mesh: MeshSnapshot) -> Set<SurfelKey> {
        var keys = Set<SurfelKey>()
        for (index, triangle) in mesh.triangles.enumerated()
        where index < mesh.classifications.count && staticClasses.contains(mesh.classifications[index]) {
            keys.insert(SurfelKey((triangle.a + triangle.b + triangle.c) / 3))
        }
        return keys
    }
}

extension MeshSurface {
    /// ARMeshClassification raw value of the floor.
    static let floorClass: UInt8 = 2

    /// The median height of the floor-classified triangles, nil when there are none.
    static func floorHeight(of mesh: MeshSnapshot) -> Float? {
        var heights: [Float] = []
        for (index, triangle) in mesh.triangles.enumerated()
        where index < mesh.classifications.count && mesh.classifications[index] == floorClass {
            heights.append((triangle.a.y + triangle.b.y + triangle.c.y) / 3)
        }
        return heights.isEmpty ? nil : heights.sorted()[heights.count / 2]
    }
}
