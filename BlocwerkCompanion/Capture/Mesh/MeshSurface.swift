/// Turns a mesh into coverage samples, leaving out what ARKit calls floor or ceiling.
enum MeshSurface {
    /// ARMeshClassification raw values that are never wall.
    static let excludedClasses: Set<UInt8> = [2, 3]

    static func samples(of mesh: MeshSnapshot) -> [SurfaceSample] {
        var samples: [SurfaceSample] = []
        samples.reserveCapacity(mesh.faceCount)
        for (index, triangle) in mesh.triangles.enumerated() {
            if index < mesh.classifications.count, excludedClasses.contains(mesh.classifications[index]) {
                continue
            }
            samples.append(contentsOf: triangle.samples(spacing: CoverageRules.patchSize / 2))
        }
        return samples
    }
}
