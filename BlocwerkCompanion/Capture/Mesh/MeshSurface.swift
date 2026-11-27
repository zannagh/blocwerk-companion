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
            samples.append(contentsOf: triangle.samples(spacing: CoverageRules.patchSize / 2))
        }
        return samples
    }
}
