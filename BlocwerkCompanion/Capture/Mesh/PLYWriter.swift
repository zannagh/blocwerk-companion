import Foundation

/// Binary little-endian PLY: float x, y, z per vertex; per face a uchar-counted uint index list
/// and a uchar classification.
enum PLYWriter {
    static func data(for mesh: MeshSnapshot) -> Data {
        var data = Data(header(for: mesh).utf8)
        data.reserveCapacity(data.count + mesh.vertices.count * 12 + mesh.faceCount * 14)
        for vertex in mesh.vertices {
            append(vertex.x, to: &data)
            append(vertex.y, to: &data)
            append(vertex.z, to: &data)
        }
        for face in 0..<mesh.faceCount {
            data.append(3)
            for corner in 0..<3 {
                append(mesh.indices[face * 3 + corner].littleEndian, to: &data)
            }
            data.append(face < mesh.classifications.count ? mesh.classifications[face] : 0)
        }
        return data
    }

    static func header(for mesh: MeshSnapshot) -> String {
        """
        ply
        format binary_little_endian 1.0
        comment Blocwerk companion: ARKit world, metres, +Y up
        element vertex \(mesh.vertices.count)
        property float x
        property float y
        property float z
        element face \(mesh.faceCount)
        property list uchar uint vertex_indices
        property uchar classification
        end_header

        """
    }

    private static func append(_ value: Float, to data: inout Data) {
        append(value.bitPattern.littleEndian, to: &data)
    }

    private static func append(_ value: UInt32, to data: inout Data) {
        withUnsafeBytes(of: value) { data.append(contentsOf: $0) }
    }
}
