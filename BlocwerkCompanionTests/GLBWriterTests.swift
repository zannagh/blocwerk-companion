import Foundation
import ImageIO
import Testing
@testable import Blocwerk

/// The model as the server takes it: one mesh, one small picture, nothing else.
struct GLBWriterTests {
    @Test func aComputedModelBecomesOneSmallGLB() throws {
        let file = URL.temporaryDirectory.appending(path: "\(UUID().uuidString).usdz")
        defer { try? FileManager.default.removeItem(at: file) }
        try HoldModelSamples.model().write(to: file)
        let glb = try GLBWriter.data(for: HoldModelFile.read(file), pictureSide: 1024)

        func number(_ at: Int) -> Int {
            glb.subdata(in: at..<at + 4).withUnsafeBytes { Int($0.loadUnaligned(as: UInt32.self)) }
        }
        #expect(glb.prefix(4) == Data("glTF".utf8) && number(4) == 2 && number(8) == glb.count)
        let text = glb.subdata(in: 20..<20 + number(12))
        let json = try #require(JSONSerialization.jsonObject(with: text) as? [String: Any])
        #expect(Set(json.keys) == [
            "asset", "scene", "scenes", "nodes", "meshes", "materials", "accessors", "bufferViews", "buffers",
            "images", "textures",
        ])
        let accessors = try #require(json["accessors"] as? [[String: Any]])
        #expect(accessors.last?["count"] as? Int == 12)

        let views = try #require(json["bufferViews"] as? [[String: Any]])
        let start = 28 + number(12) + (try #require(views[4]["byteOffset"] as? Int))
        let picture = glb.subdata(in: start..<start + (try #require(views[4]["byteLength"] as? Int)))
        let source = try #require(CGImageSourceCreateWithData(picture as CFData, nil))
        let image = try #require(CGImageSourceCreateImageAtIndex(source, 0, nil))
        #expect(image.width == 1024 && CGImageSourceGetType(source) as String? == "public.jpeg")
    }
}
