import CoreGraphics
import Foundation
import ImageIO

/// Decodes a texture and its mask, scaled down so the whole model fits in memory.
enum ModelImageDecoder {
    static let maximumSide = 2048

    static func texture(image: URL, mask: URL?, a: ClosedRange<Float>, b: ClosedRange<Float>) -> ModelTexture? {
        guard let picture = thumbnail(of: image) else {
            return nil
        }
        let width = picture.width
        let height = picture.height
        let pixels = draw(picture, width: width, height: height)
        let maskBytes = mask.flatMap(thumbnail).map { gray($0, width: width, height: height) }
            ?? Array(repeating: 255, count: width * height)
        return ModelTexture(width: width, height: height, pixels: pixels, mask: maskBytes, aRange: a, bRange: b)
    }

    private static func thumbnail(of url: URL) -> CGImage? {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil) else {
            return nil
        }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceThumbnailMaxPixelSize: maximumSide,
            kCGImageSourceCreateThumbnailWithTransform: false,
        ]
        return CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
    }

    /// BGRA, opaque.
    private static func draw(_ image: CGImage, width: Int, height: Int) -> [UInt32] {
        var pixels = [UInt32](repeating: 0, count: width * height)
        pixels.withUnsafeMutableBytes { buffer in
            let info = CGImageAlphaInfo.noneSkipFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue
            let context = CGContext(
                data: buffer.baseAddress, width: width, height: height, bitsPerComponent: 8,
                bytesPerRow: width * 4, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: info)
            context?.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
        }
        return pixels
    }

    private static func gray(_ image: CGImage, width: Int, height: Int) -> [UInt8] {
        var bytes = [UInt8](repeating: 0, count: width * height)
        bytes.withUnsafeMutableBytes { buffer in
            let context = CGContext(
                data: buffer.baseAddress, width: width, height: height, bitsPerComponent: 8,
                bytesPerRow: width, space: CGColorSpaceCreateDeviceGray(),
                bitmapInfo: CGImageAlphaInfo.none.rawValue)
            context?.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
        }
        return bytes
    }
}
