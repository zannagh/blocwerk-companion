import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers
import simd
@testable import Blocwerk

/// Made-up hold models: a flat square facing the camera, written as the app and the server write GLB files.
enum ProductModelSamples {
    /// Top half `top`, bottom half `bottom`.
    static func picture(top: CGColor, bottom: CGColor, type: UTType = .jpeg, side: Int = 64) -> Data {
        let space = CGColorSpace(name: CGColorSpace.sRGB)!
        let context = CGContext(
            data: nil, width: side, height: side, bitsPerComponent: 8, bytesPerRow: 0, space: space,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        context.setFillColor(top)
        context.fill(CGRect(x: 0, y: side / 2, width: side, height: side / 2))
        context.setFillColor(bottom)
        context.fill(CGRect(x: 0, y: 0, width: side, height: side / 2))
        let result = NSMutableData()
        let target = CGImageDestinationCreateWithData(result, type.identifier as CFString, 1, nil)!
        let options = [kCGImageDestinationLossyCompressionQuality: 1] as CFDictionary
        CGImageDestinationAddImage(target, context.makeImage()!, options)
        CGImageDestinationFinalize(target)
        return result as Data
    }

    static func colour(_ red: CGFloat, _ green: CGFloat, _ blue: CGFloat) -> CGColor {
        CGColor(srgbRed: red, green: green, blue: blue, alpha: 1)
    }

    /// A 20 cm square in the x-y plane, facing +z, the picture's top at +y.
    static func quad() -> HoldMesh {
        var mesh = HoldMesh()
        mesh.positions = [[-0.1, -0.1, 0], [0.1, -0.1, 0], [0.1, 0.1, 0], [-0.1, 0.1, 0]]
        mesh.normals = Array(repeating: [0, 0, 1], count: 4)
        // USD counts rows from the bottom; the writer turns them round.
        mesh.textureCoordinates = [[0, 0], [1, 0], [1, 1], [0, 1]]
        mesh.indices = [0, 1, 2, 0, 2, 3]
        return mesh
    }

    static func glb(picture: Data? = picture(top: colour(1, 0, 0), bottom: colour(0, 0, 1))) throws -> Data {
        let model = HoldModelFile(mesh: quad(), colour: picture.map { StoredZip.Entry(name: "a.jpg", data: $0) })
        return try GLBWriter.data(for: model, pictureSide: 64)
    }

    /// The parts of a GLB, to change one thing and put it together again.
    static func parts(_ glb: Data) throws -> (json: [String: Any], binary: Data) {
        let jsonLength = Int(glb.withUnsafeBytes { $0.loadUnaligned(fromByteOffset: 12, as: UInt32.self) })
        let text = glb.subdata(in: 20..<20 + jsonLength)
        let json = try JSONSerialization.jsonObject(with: text) as! [String: Any]
        return (json, glb.subdata(in: 28 + jsonLength..<glb.count))
    }

    static func assembled(_ json: [String: Any], _ binary: Data) throws -> Data {
        var text = try JSONSerialization.data(withJSONObject: json, options: .sortedKeys)
        text.append(Data(repeating: 0x20, count: (4 - text.count % 4) % 4))
        var file = Data()
        for value in [0x4654_6C67, 2, UInt32(28 + text.count + binary.count), UInt32(text.count), 0x4E4F_534A] {
            file.append(bytes(value))
        }
        file.append(text)
        file.append(bytes(UInt32(binary.count)))
        file.append(bytes(0x004E_4942))
        return file + binary
    }

    static func bytes(_ value: UInt32) -> Data {
        withUnsafeBytes(of: value.littleEndian) { Data($0) }
    }
}
