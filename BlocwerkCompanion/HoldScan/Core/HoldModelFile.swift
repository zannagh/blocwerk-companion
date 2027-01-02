import Foundation
import ModelIO
import simd

/// A model with its pictures, read from and written to USDZ.
struct HoldModelFile: Sendable {
    /// What was measured.
    var mesh: HoldMesh
    /// The faces added to close the hold: a guess, kept apart from what was measured. Nil where none were added.
    var closing: HoldMesh?
    /// PNG or JPEG data as it lies in the file.
    var colour: StoredZip.Entry?
    var bumps: StoredZip.Entry?

    /// Names the added faces in the file.
    static let closingName = "Closing"

    static func read(_ url: URL) throws -> HoldModelFile {
        let asset = MDLAsset(url: url)
        let meshes = asset.childObjects(of: MDLMesh.self).compactMap { $0 as? MDLMesh }
        var all = HoldMesh()
        var closing = HoldMesh()
        for mesh in meshes where mesh.name != closingName {
            append(mesh, to: &all)
        }
        for mesh in meshes where mesh.name == closingName {
            append(mesh, to: &closing)
        }
        guard all.triangleCount > 0 else {
            throw HoldScanError.emptyModel
        }
        let pictures = StoredZip.read(try Data(contentsOf: url)).filter {
            ["png", "jpg", "jpeg"].contains(($0.name as NSString).pathExtension.lowercased())
        }
        let colour = pictures.first { $0.name.contains("_tex") || $0.name.contains("diffuse") } ?? pictures.first
        let bumps = pictures.first { $0.name.contains("_norm") }
        return HoldModelFile(
            mesh: all, closing: closing.triangleCount == 0 ? nil : closing, colour: colour,
            bumps: bumps == colour ? nil : bumps)
    }

    func write(to url: URL) throws {
        var entries = [StoredZip.Entry(name: "hold.usda", data: Data(HoldModelText.text(for: self).utf8))]
        entries += [colour, bumps].compactMap(\.self).map {
            StoredZip.Entry(name: "textures/" + ($0.name as NSString).lastPathComponent, data: $0.data)
        }
        try StoredZip.write(entries).write(to: url, options: .atomic)
    }

    private static func append(_ mesh: MDLMesh, to all: inout HoldMesh) {
        let place = MDLTransform.globalTransform(with: mesh, atTime: 0)
        if mesh.vertexAttributeData(forAttributeNamed: MDLVertexAttributeNormal) == nil {
            mesh.addNormals(withAttributeNamed: MDLVertexAttributeNormal, creaseThreshold: 0.5)
        }
        let first = UInt32(all.positions.count)
        let count = mesh.vertexCount
        let positions = vectors(mesh, MDLVertexAttributePosition, .float3, count)
        let normals = vectors(mesh, MDLVertexAttributeNormal, .float3, count)
        let textures = vectors(mesh, MDLVertexAttributeTextureCoordinate, .float2, count)
        for index in 0..<count {
            let position = place * SIMD4(positions[index], 1)
            let normal = place * SIMD4(normals[index], 0)
            let direction = SIMD3(normal.x, normal.y, normal.z)
            all.positions.append(SIMD3(position.x, position.y, position.z))
            all.normals.append(simd_length(direction) > 0 ? simd_normalize(direction) : [0, 0, 1])
            all.textureCoordinates.append(SIMD2(textures[index].x, textures[index].y))
        }
        for part in (mesh.submeshes ?? []).compactMap({ $0 as? MDLSubmesh }) where part.geometryType == .triangles {
            let buffer = part.indexBuffer(asIndexType: .uInt32)
            let bytes = UnsafeRawBufferPointer(start: buffer.map().bytes, count: part.indexCount * 4)
            all.indices += bytes.bindMemory(to: UInt32.self).map { $0 + first }
        }
    }

    private static func vectors(
        _ mesh: MDLMesh, _ name: String, _ format: MDLVertexFormat, _ count: Int
    ) -> [SIMD3<Float>] {
        guard let data = mesh.vertexAttributeData(forAttributeNamed: name, as: format) else {
            return Array(repeating: .zero, count: count)
        }
        return (0..<count).map { index in
            let values = (data.dataStart + index * data.stride).assumingMemoryBound(to: Float.self)
            return SIMD3(values[0], values[1], format == .float3 ? values[2] : 0)
        }
    }
}
