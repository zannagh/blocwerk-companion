import RealityKit

enum PatchMeshBuilder {
    static func descriptor(for geometry: OverlayGeometry) -> MeshDescriptor {
        var descriptor = MeshDescriptor(name: "coverage")
        descriptor.positions = MeshBuffers.Positions(geometry.positions)
        descriptor.normals = MeshBuffers.Normals(geometry.normals)
        descriptor.primitives = .triangles(geometry.indices)
        return descriptor
    }
}
