import ARKit

/// Copies ARKit's reconstructed mesh into world coordinates.
enum ARMeshExtractor {
    /// Each anchor's mesh on its own, by the anchor's identifier.
    static func byAnchor(_ anchors: [ARMeshAnchor]) -> [UUID: MeshSnapshot] {
        Dictionary(anchors.map { ($0.identifier, snapshot(of: [$0], worldFrame: 0)) }) { _, newer in newer }
    }

    static func snapshot(of anchors: [ARMeshAnchor], worldFrame: Int) -> MeshSnapshot {
        var mesh = MeshSnapshot(worldFrame: worldFrame)
        for anchor in anchors {
            let geometry = anchor.geometry
            mesh.append(
                vertices: vertices(of: geometry, transform: anchor.transform),
                indices: indices(of: geometry.faces),
                classifications: classifications(of: geometry))
        }
        return mesh
    }

    private static func vertices(of geometry: ARMeshGeometry, transform: simd_float4x4) -> [SIMD3<Float>] {
        let source = geometry.vertices
        let base = source.buffer.contents().advanced(by: source.offset)
        return (0..<source.count).map { index in
            let pointer = base.advanced(by: index * source.stride).assumingMemoryBound(to: Float.self)
            let local = SIMD4<Float>(pointer[0], pointer[1], pointer[2], 1)
            let world = transform * local
            return SIMD3<Float>(world.x, world.y, world.z)
        }
    }

    private static func indices(of faces: ARGeometryElement) -> [UInt32] {
        let count = faces.count * faces.indexCountPerPrimitive
        let base = faces.buffer.contents()
        if faces.bytesPerIndex == 2 {
            let pointer = base.assumingMemoryBound(to: UInt16.self)
            return (0..<count).map { UInt32(pointer[$0]) }
        }
        let pointer = base.assumingMemoryBound(to: UInt32.self)
        return Array(UnsafeBufferPointer(start: pointer, count: count))
    }

    private static func classifications(of geometry: ARMeshGeometry) -> [UInt8] {
        guard let source = geometry.classification else {
            return []
        }
        let base = source.buffer.contents().advanced(by: source.offset)
        return (0..<source.count).map {
            base.advanced(by: $0 * source.stride).assumingMemoryBound(to: UInt8.self).pointee
        }
    }
}
