import CoreGraphics
import Foundation
import ImageIO
import simd

/// The pixels of a model's picture, at the size it is sent in, as red, green and blue from 0 to 1.
struct HoldPicturePixels {
    static let longestSide = 1024

    let width: Int
    let height: Int
    private let bytes: [UInt8]

    init?(_ data: Data) {
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceThumbnailMaxPixelSize: Self.longestSide,
        ]
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary),
              let colours = CGColorSpace(name: CGColorSpace.sRGB)
        else {
            return nil
        }
        let (width, height) = (image.width, image.height)
        var bytes = [UInt8](repeating: 0, count: width * height * 4)
        let isDrawn = bytes.withUnsafeMutableBytes { buffer in
            let context = CGContext(
                data: buffer.baseAddress, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4,
                space: colours, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)
            context?.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
            return context != nil
        }
        guard isDrawn else {
            return nil
        }
        (self.width, self.height, self.bytes) = (width, height, bytes)
    }

    /// The pixel a texture coordinate shows. Coordinates count from the lower left, pixels from the upper left.
    func pixel(at coordinate: SIMD2<Float>) -> SIMD2<Int> {
        let inside = simd_clamp(coordinate, .zero, .one)
        return SIMD2(
            min(width - 1, Int(inside.x * Float(width))), min(height - 1, Int((1 - inside.y) * Float(height))))
    }

    func coordinate(of pixel: SIMD2<Int>) -> SIMD2<Float> {
        SIMD2((Float(pixel.x) + 0.5) / Float(width), 1 - (Float(pixel.y) + 0.5) / Float(height))
    }

    func colour(_ pixel: SIMD2<Int>) -> SIMD3<Float> {
        let x = min(width - 1, max(0, pixel.x))
        let start = (min(height - 1, max(0, pixel.y)) * width + x) * 4
        return SIMD3(Float(bytes[start]), Float(bytes[start + 1]), Float(bytes[start + 2])) / 255
    }
}
