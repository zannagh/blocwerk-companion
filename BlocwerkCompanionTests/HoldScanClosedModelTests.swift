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

    /// More than half under chalk: white where it lies thick, pale where it is smeared, by little or by much.
    @Test(arguments: [SIMD3<Float>(0.5, 0.57, 0.72), SIMD3<Float>(0.45, 0.55, 0.8)])
    func aHalfChalkedHoldShowsItsPlastic(smeared: SIMD3<Float>) throws {
        let blue: SIMD3<Float> = [0.08, 0.16, 0.55]

        let found = try Self.colour { x, _ in x < 0.15 ? [0.94, 0.94, 0.92] : x < 0.7 ? smeared : blue }

        #expect(simd_distance(found, blue) < 0.05)
    }

    /// A shadow keeps the strength of the colour, even a little more of it, and must not make the colour dark.
    @Test func aDeepShadowDoesNotDarkenThePlastic() throws {
        let blue: SIMD3<Float> = [0.08, 0.16, 0.55]

        let found = try Self.colour { x, _ in x < 0.4 ? [0.01, 0.025, 0.14] : blue }

        #expect(simd_distance(found, blue) < 0.05)
    }

    /// A dark reddish shadow has a strong colour for its darkness: without leaving out the darkest it would win.
    @Test func aShadowedGreyHoldIsNotTheShadowsColour() throws {
        let grey: SIMD3<Float> = [0.5, 0.5, 0.52]

        let found = try Self.colour { x, _ in x < 0.27 ? [0.1, 0.02, 0.02] : x < 0.77 ? grey : [0.93, 0.93, 0.93] }

        #expect(simd_distance(found, grey) < 0.05)
    }

    /// A little tape or another hold's rubber on it does not make a grey hold that colour.
    @Test func aGreyHoldStaysGrey() throws {
        let grey: SIMD3<Float> = [0.5, 0.5, 0.52]

        let found = try Self.colour { x, y in
            if x < 0.1 { return [0.75, 0.1, 0.1] }
            if y < 0.2 { return [0.08, 0.08, 0.08] }
            return x > 0.7 ? [0.93, 0.93, 0.93] : grey
        }

        #expect(simd_distance(found, grey) < 0.05)
    }

    /// The colour of the spot that is found for a dome with this picture.
    private static func colour(_ paint: (Float, Float) -> SIMD3<Float>) throws -> SIMD3<Float> {
        let picture = try Self.picture(paint)
        let place = try #require(HoldMainColour.place(in: try texturedDome(), picture: picture))
        let pixels = try #require(HoldPicturePixels(picture))
        return pixels.colour(pixels.pixel(at: place))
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
