import Foundation
import ImageIO
import UniformTypeIdentifiers

/// Keeps a photo under the instance's limit for one photo with a scan (30 MiB): a larger one is scaled down as JPEG,
/// smaller each try, and refused with a clear sentence when even that does not fit or it is not an image.
enum ScanPhotoSizing {
    static let maxBytes = 30 * 1024 * 1024

    static func fit(_ data: Data, maxBytes: Int = maxBytes) throws -> Data {
        guard data.count > maxBytes else {
            return data
        }
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
              let width = properties[kCGImagePropertyPixelWidth] as? Int, let height = properties[kCGImagePropertyPixelHeight] as? Int
        else {
            throw ScanUploadError.package("A panel photo is larger than the server takes (30 MB) and could not be made smaller.")
        }
        var side = max(width, height)
        while side >= 512 {
            side = side * 3 / 4
            if let smaller = jpeg(source, maxSide: side), smaller.count <= maxBytes {
                return smaller
            }
        }
        throw ScanUploadError.package("A panel photo is larger than the server takes (30 MB) and could not be made smaller.")
    }

    private static func jpeg(_ source: CGImageSource, maxSide: Int) -> Data? {
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceThumbnailMaxPixelSize: maxSide,
            kCGImageSourceCreateThumbnailWithTransform: true,
        ]
        guard let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else {
            return nil
        }
        let output = NSMutableData()
        guard let destination = CGImageDestinationCreateWithData(output, UTType.jpeg.identifier as CFString, 1, nil) else {
            return nil
        }
        CGImageDestinationAddImage(destination, image, [kCGImageDestinationLossyCompressionQuality: 0.85] as CFDictionary)
        return CGImageDestinationFinalize(destination) ? output as Data : nil
    }
}
