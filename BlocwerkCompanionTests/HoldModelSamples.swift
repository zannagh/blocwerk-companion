import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers
@testable import Blocwerk

/// A four-cornered shape with a large colour picture, as a computed model has one.
enum HoldModelSamples {
    static func model(pictureSide: Int = 2048) -> HoldModelFile {
        var mesh = HoldMesh()
        mesh.positions = [[0, 0, 0], [0.1, 0, 0], [0, 0.08, 0], [0.02, 0.02, 0.05]]
        mesh.normals = Array(repeating: [0, 0, 1], count: 4)
        mesh.textureCoordinates = [[0, 0], [1, 0], [0, 1], [0.5, 0.25]]
        mesh.indices = [0, 2, 1, 0, 1, 3, 1, 2, 3, 2, 0, 3]
        return HoldModelFile(mesh: mesh, colour: StoredZip.Entry(name: "hold_tex0.png", data: png(side: pictureSide)))
    }

    private static func png(side: Int) -> Data {
        let context = CGContext(
            data: nil, width: side, height: side, bitsPerComponent: 8, bytesPerRow: 0,
            space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
        context.setFillColor(red: 0.1, green: 0.4, blue: 0.9, alpha: 1)
        context.fill(CGRect(x: 0, y: 0, width: side, height: side))
        let data = NSMutableData()
        let target = CGImageDestinationCreateWithData(data, UTType.png.identifier as CFString, 1, nil)!
        CGImageDestinationAddImage(target, context.makeImage()!, nil)
        CGImageDestinationFinalize(target)
        return data as Data
    }
}
