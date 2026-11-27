import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

/// Lossless single-channel PNGs for depth (16-bit) and confidence (8-bit).
enum GrayPNGEncoder {
    static func depth(_ plane: PlaneData) throws -> Data {
        try encode(
            DepthMillimetres.bigEndianData(fromFloat32: plane.bytes),
            width: plane.width, height: plane.height,
            bits: 16, order: .byteOrder16Big)
    }

    static func confidence(_ plane: PlaneData) throws -> Data {
        try encode(
            plane.bytes, width: plane.width, height: plane.height, bits: 8, order: .byteOrderDefault)
    }

    private static func encode(
        _ pixels: Data, width: Int, height: Int, bits: Int, order: CGBitmapInfo
    ) throws -> Data {
        let output = NSMutableData()
        // Device gray: the values are stored as they are, without a colour conversion.
        guard let provider = CGDataProvider(data: pixels as CFData),
              let image = CGImage(
                  width: width, height: height,
                  bitsPerComponent: bits, bitsPerPixel: bits, bytesPerRow: width * bits / 8,
                  space: CGColorSpaceCreateDeviceGray(),
                  bitmapInfo: order.union(CGBitmapInfo(rawValue: CGImageAlphaInfo.none.rawValue)),
                  provider: provider, decode: nil, shouldInterpolate: false, intent: .defaultIntent),
              let destination = CGImageDestinationCreateWithData(
                  output, UTType.png.identifier as CFString, 1, nil)
        else {
            throw RecordingError.depthEncodingFailed
        }
        CGImageDestinationAddImage(destination, image, nil)
        guard CGImageDestinationFinalize(destination) else {
            throw RecordingError.depthEncodingFailed
        }
        return output as Data
    }
}
