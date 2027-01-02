import Foundation
import Testing
import simd
@testable import Blocwerk

/// The reader takes exactly what the server writes; the file is data from outside.
struct ProductModelReaderTests {
    private typealias Samples = ProductModelSamples

    @Test func readsWhatTheServerWrites() throws {
        let mesh = try ProductModelReader.read(try Samples.glb())
        #expect(mesh.positions.count == 4 && mesh.indices == [0, 1, 2, 0, 2, 3])
        #expect(mesh.normals.first == [0, 0, 1])
        // The picture's rows are counted from the top: the corner at +y reads row 0.
        #expect(mesh.uvs[3] == [0, 0])
        #expect(mesh.picture?.width == 64)
        #expect(mesh.size == [0.2, 0.2, 0])
    }

    /// The server leaves out the picture or the normals when the upload had none, and may add a colour.
    @Test func takesTheServersOtherForms() throws {
        var (json, binary) = try Samples.parts(try Samples.glb(picture: nil))
        var meshes = json["meshes"] as! [[String: Any]]
        var primitives = meshes[0]["primitives"] as! [[String: Any]]
        var attributes = primitives[0]["attributes"] as! [String: Any]
        attributes["NORMAL"] = nil
        primitives[0]["attributes"] = attributes
        meshes[0]["primitives"] = primitives
        json["meshes"] = meshes
        json["materials"] = [["pbrMetallicRoughness": ["baseColorFactor": [0.5, 0.25, 1, 1]], "doubleSided": true]]

        let mesh = try ProductModelReader.read(try Samples.assembled(json, binary))

        #expect(mesh.normals.isEmpty && mesh.picture == nil)
        #expect(mesh.color == [0.5, 0.25, 1, 1])
    }

    @Test func refusesAFileCutShortAnywhere() throws {
        let glb = try Samples.glb()
        for length in stride(from: 0, to: glb.count, by: 7) {
            #expect(throws: ProductModelReadError.self) { try ProductModelReader.read(glb.prefix(length)) }
        }
    }

    @Test func refusesMoreThanFiveMegabytes() throws {
        var (json, binary) = try Samples.parts(try Samples.glb())
        binary.append(Data(count: 5 * 1024 * 1024))
        json["buffers"] = [["byteLength": binary.count]]
        let big = try Samples.assembled(json, binary)
        #expect(throws: ProductModelReadError.self) { try ProductModelReader.read(big) }
    }

    @Test func refusesAnIndexPastThePoints() throws {
        var glb = try Samples.glb()
        let (_, binary) = try Samples.parts(glb)
        // The indices are the fourth view: after 4 positions, 4 normals and 4 texture places.
        let at = glb.count - binary.count + 48 + 48 + 32
        glb.replaceSubrange(at..<at + 4, with: Samples.bytes(4))
        #expect(throws: ProductModelReadError.self) { try ProductModelReader.read(glb) }
    }

    @Test func refusesAPointThatIsNowhere() throws {
        var glb = try Samples.glb()
        let (_, binary) = try Samples.parts(glb)
        let at = glb.count - binary.count
        glb.replaceSubrange(at..<at + 4, with: Samples.bytes(Float.nan.bitPattern))
        #expect(throws: ProductModelReadError.self) { try ProductModelReader.read(glb) }
    }

    /// Each changes one thing the server never writes, or a number that points outside the file.
    @Test(arguments: [
        ("bufferViews", 0, "byteOffset", 1_000_000), ("bufferViews", 0, "byteOffset", -4),
        ("bufferViews", 0, "byteLength", 1_000_000), ("bufferViews", 0, "byteStride", 24),
        ("bufferViews", 3, "byteLength", -1), ("accessors", 0, "count", 1_000_000_000),
        ("accessors", 0, "count", -1), ("accessors", 0, "bufferView", 9), ("accessors", 3, "count", 5),
        ("accessors", 0, "byteOffset", 12), ("accessors", 1, "componentType", 5121), ("accessors", 2, "count", 3),
        ("nodes", 0, "mesh", 3), ("buffers", 0, "byteLength", 10_000_000)
    ])
    func refusesNumbersThatDoNotFit(table: String, row: Int, key: String, value: Int) throws {
        var (json, binary) = try Samples.parts(try Samples.glb())
        var rows = json[table] as! [[String: Any]]
        rows[row][key] = value
        json[table] = rows
        let glb = try Samples.assembled(json, binary)
        #expect(throws: ProductModelReadError.self) { try ProductModelReader.read(glb) }
    }

    @Test(arguments: [
        ("extensionsRequired", #"["KHR_draco_mesh_compression"]"#),
        ("nodes", #"[{"mesh":0,"translation":[1,2,3]}]"#), ("nodes", #"[{"mesh":0},{"mesh":0}]"#),
        ("images", #"[{"uri":"https://example.com/a.jpg"}]"#),
        ("buffers", #"[{"byteLength":8,"uri":"a.bin"}]"#), ("meshes", "[]"), ("accessors", #""no""#),
        ("scene", "7"), ("meshes", #"[{"primitives":[]}]"#)
    ])
    func refusesAnythingElse(key: String, replacement: String) throws {
        var (json, binary) = try Samples.parts(try Samples.glb())
        json[key] = try JSONSerialization.jsonObject(with: Data(replacement.utf8), options: .fragmentsAllowed)
        let glb = try Samples.assembled(json, binary)
        #expect(throws: ProductModelReadError.self) { try ProductModelReader.read(glb) }
    }

    /// The writer makes a JPEG of any picture, so the PNG is put in its place by hand.
    @Test func refusesAPictureThatIsNoJpeg() throws {
        let png = Samples.picture(top: Samples.colour(1, 0, 0), bottom: Samples.colour(0, 1, 0), type: .png)
        var (json, binary) = try Samples.parts(try Samples.glb(picture: nil))
        var views = json["bufferViews"] as! [[String: Any]]
        views.append(["buffer": 0, "byteOffset": binary.count, "byteLength": png.count])
        binary.append(png)
        binary.append(Data(count: (4 - binary.count % 4) % 4))
        json["bufferViews"] = views
        json["buffers"] = [["byteLength": binary.count]]
        json["images"] = [["bufferView": 4, "mimeType": "image/jpeg"]]
        json["textures"] = [["source": 0]]
        json["materials"] = [["pbrMetallicRoughness": ["baseColorTexture": ["index": 0]]]]
        let glb = try Samples.assembled(json, binary)
        #expect(throws: ProductModelReadError.self) { try ProductModelReader.read(glb) }
    }
}
