import CoreGraphics
import Foundation
import ImageIO
import simd
import UniformTypeIdentifiers

/// One model as a binary glTF: the mesh as it is, the colours as one small JPEG. The Mac tool writes the same.
enum GLBWriter {
    static func data(for model: HoldModelFile, pictureSide: Int) throws -> Data {
        // One mesh and one material, as the server keeps it: the added faces are only its last triangles.
        let mesh = model.body
        let picture = try model.colour.map { try jpeg($0.data, side: pictureSide) }
        var binary = Data()
        var views: [[String: Any]] = []
        func add(_ data: Data, target: Int? = nil) {
            var view: [String: Any] = ["buffer": 0, "byteOffset": binary.count, "byteLength": data.count]
            view["target"] = target
            views.append(view)
            binary.append(data)
            binary.append(Data(count: (4 - binary.count % 4) % 4))
        }
        add(floats(mesh.positions.flatMap { [$0.x, $0.y, $0.z] }), target: 34962)
        add(floats(mesh.normals.flatMap { [$0.x, $0.y, $0.z] }), target: 34962)
        // glTF counts the rows of a picture from the top.
        add(floats(mesh.textureCoordinates.flatMap { [$0.x, 1 - $0.y] }), target: 34962)
        add(mesh.indices.withUnsafeBytes { Data($0) }, target: 34963)
        if let picture {
            add(picture)
        }
        let text = try JSONSerialization.data(
            withJSONObject: description(of: mesh, views: views, bytes: binary.count, hasPicture: picture != nil),
            // The same model gives the same file.
            options: .sortedKeys)
        return file(text: text, binary: binary)
    }

    private static func description(
        of mesh: HoldMesh, views: [[String: Any]], bytes: Int, hasPicture: Bool
    ) -> [String: Any] {
        let low = mesh.positions.reduce(mesh.positions[0]) { simd_min($0, $1) }
        let high = mesh.positions.reduce(mesh.positions[0]) { simd_max($0, $1) }
        let points = mesh.positions.count
        var surface: [String: Any] = ["metallicFactor": 0, "roughnessFactor": 0.8]
        if hasPicture {
            surface["baseColorTexture"] = ["index": 0]
        }
        var root: [String: Any] = [
            "asset": ["version": "2.0"], "scene": 0, "scenes": [["nodes": [0]]], "nodes": [["mesh": 0]],
            "meshes": [["primitives": [[
                "attributes": ["POSITION": 0, "NORMAL": 1, "TEXCOORD_0": 2], "indices": 3, "material": 0,
            ]]]],
            "materials": [["pbrMetallicRoughness": surface, "doubleSided": true]],
            "accessors": [
                ["bufferView": 0, "componentType": 5126, "count": points, "type": "VEC3",
                 "min": [low.x, low.y, low.z], "max": [high.x, high.y, high.z]],
                ["bufferView": 1, "componentType": 5126, "count": points, "type": "VEC3"],
                ["bufferView": 2, "componentType": 5126, "count": points, "type": "VEC2"],
                ["bufferView": 3, "componentType": 5125, "count": mesh.indices.count, "type": "SCALAR"],
            ],
            "bufferViews": views, "buffers": [["byteLength": bytes]],
        ]
        if hasPicture {
            root["images"] = [["bufferView": 4, "mimeType": "image/jpeg"]]
            root["textures"] = [["source": 0]]
        }
        return root
    }

    private static func file(text: Data, binary: Data) -> Data {
        let text = text + Data(repeating: 0x20, count: (4 - text.count % 4) % 4)
        var file = Data()
        for value in [0x4654_6C67, 2, UInt32(28 + text.count + binary.count), UInt32(text.count), 0x4E4F_534A] {
            file.append(bytes(value))
        }
        file.append(text)
        file.append(bytes(UInt32(binary.count)))
        file.append(bytes(0x004E_4942))
        return file + binary
    }

    private static func bytes(_ value: UInt32) -> Data {
        withUnsafeBytes(of: value.littleEndian) { Data($0) }
    }

    private static func floats(_ values: [Float]) -> Data {
        values.withUnsafeBytes { Data($0) }
    }

    private static func jpeg(_ data: Data, side: Int) throws -> Data {
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceThumbnailMaxPixelSize: side,
        ]
        let result = NSMutableData()
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary),
              let target = CGImageDestinationCreateWithData(result, UTType.jpeg.identifier as CFString, 1, nil)
        else {
            throw HoldScanError.unreadableColours
        }
        CGImageDestinationAddImage(target, image, [kCGImageDestinationLossyCompressionQuality: 0.8] as CFDictionary)
        CGImageDestinationFinalize(target)
        return result as Data
    }
}
