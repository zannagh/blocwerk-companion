import RealityKit

enum PatchMeshBuilder {
    static func descriptor(for geometry: PatchGeometry) -> MeshDescriptor {
        var descriptor = MeshDescriptor(name: "patches")
        descriptor.positions = MeshBuffers.Positions(geometry.positions)
        descriptor.normals = MeshBuffers.Normals(geometry.normals)
        descriptor.primitives = .triangles(geometry.indices)
        return descriptor
    }
}
