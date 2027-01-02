@testable import Blocwerk
import CoreGraphics
import Foundation
import ImageIO
import simd
import Testing
import UniformTypeIdentifiers

/// The closed model in its files: what was measured, what was added and its colour.
struct HoldScanClosedModelTests {
    private static let red: SIMD3<Float> = [0.8, 0.1, 0.1]

    @Test func theMainColourIsTheHoldsAndNotChalkShadowOrABolt() throws {
        let mesh = try Self.texturedDome()
        // Chalk over a quarter, a dark shadow over a sixth and a black bolt.
        let picture = try Self.picture { x, y in
            if x < 0.25 { return [0.95, 0.95, 0.93] }
            if y < 0.17 { return [0.08, 0.02, 0.02] }
            return abs(x - 0.5) < 0.05 && abs(y - 0.5) < 0.05 ? [0.05, 0.05, 0.05] : Self.red
        }

        let place = try #require(HoldMainColour.place(in: mesh, picture: picture))

        let pixels = try #require(HoldPicturePixels(picture))
        #expect(simd_distance(pixels.colour(pixels.pixel(at: place)), Self.red) < 0.05)
    }

    @Test func theAddedFacesAreKeptApartAndShowThatColour() throws {
        let mesh = try Self.texturedDome()
        let colour = StoredZip.Entry(name: "textures/a_tex0.png", data: try Self.picture { _, _ in Self.red })
        let closed = try #require(HoldModelFile(mesh: mesh, colour: colour).closed())
        let url = URL.temporaryDirectory.appending(path: UUID().uuidString + ".usdz")
        defer { try? FileManager.default.removeItem(at: url) }

        try closed.write(to: url)
        let read = try HoldModelFile.read(url)

        // The measured part as it was.
        #expect(read.mesh.triangleCount == mesh.triangleCount)
        #expect(simd_distance(read.mesh.size, mesh.size) < 1e-5)
        let added = try #require(read.closing)
        #expect(added.triangleCount == closed.closing?.triangleCount)
        #expect(Set(added.textureCoordinates.map { SIMD2<Int32>($0 * 10_000) }).count == 1)
        #expect(read.colour == colour)
    }

    @Test func theSentModelIsTheWholeBodyInOneMesh() throws {
        let mesh = try Self.texturedDome()
        let closed = try #require(HoldModelFile(mesh: mesh).closed())

        let glb = try GLBWriter.data(for: closed, pictureSide: 1024)

        let text = glb.subdata(in: 20..<(20 + Int(glb[12]) + Int(glb[13]) << 8))
        let root = try #require(try JSONSerialization.jsonObject(with: text) as? [String: Any])
        let accessors = try #require(root["accessors"] as? [[String: Any]])
        #expect(accessors[3]["count"] as? Int == closed.body.indices.count)
        #expect((root["materials"] as? [Any])?.count == 1)
        #expect(glb.count < ScanLinkText.mostBytes)
    }

    @Test func aModelThatCannotBeClosedIsWrittenAsItWas() throws {
        let url = URL.temporaryDirectory.appending(path: UUID().uuidString + ".usdz")
        defer { try? FileManager.default.removeItem(at: url) }
        let fin = HoldScanClosingShapes.fin()

        let numbers = try HoldShapeFiles.write(HoldModelFile(mesh: fin), colouredLike: fin, to: url)

        #expect(numbers.closed == false)
        #expect(numbers.triangles == fin.triangleCount)
        #expect(try HoldModelFile.read(url).closing == nil)
    }

    private static func texturedDome() throws -> HoldMesh {
        var mesh = try HoldScanClosingShapes.dome()
        mesh.textureCoordinates = mesh.positions.map { SIMD2($0.x, $0.y) * 10 + 0.5 }
        return mesh
    }

    /// A square picture; `colour` gets the place from the upper left, 0 to 1.
    private static func picture(_ colour: (Float, Float) -> SIMD3<Float>) throws -> Data {
        let side = 512
        var bytes: [UInt8] = []
        for row in 0..<side {
            for column in 0..<side {
                let value = colour(Float(column) / Float(side), Float(row) / Float(side)) * 255
                bytes += [UInt8(value.x), UInt8(value.y), UInt8(value.z), 255]
            }
        }
        let provider = try #require(CGDataProvider(data: Data(bytes) as CFData))
        let image = try #require(CGImage(
            width: side, height: side, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: side * 4,
            space: CGColorSpace(name: CGColorSpace.sRGB)!,
            bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.noneSkipLast.rawValue),
            provider: provider, decode: nil, shouldInterpolate: false, intent: .defaultIntent))
        let data = NSMutableData()
        let target = try #require(CGImageDestinationCreateWithData(data, UTType.png.identifier as CFString, 1, nil))
        CGImageDestinationAddImage(target, image, nil)
        #expect(CGImageDestinationFinalize(target))
        return data as Data
    }
}
