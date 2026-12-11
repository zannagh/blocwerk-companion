import Foundation
import ImageIO
import UniformTypeIdentifiers

/// A library photo made ready for Wall Training on the phone: upright, as JPEG without metadata, and no larger than
/// `maxPixels`. ImageIO decodes it straight to that size, so a 48 MP photo never sits in memory at full size before
/// the instance would refuse it.
enum TrainingPhoto {
    /// At most 24 MP: sharp enough to label, and well below the instance's own pixel limit for training photos.
    static let maxPixels = 24_000_000

    /// The JPEG to upload, or nil when the data is not an image ImageIO reads.
    static func jpeg(from data: Data, maxPixels: Int = maxPixels, quality: Double = 0.92) -> Data? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
              let width = properties[kCGImagePropertyPixelWidth] as? Int,
              let height = properties[kCGImagePropertyPixelHeight] as? Int,
              width > 0, height > 0
        else {
            return nil
        }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceThumbnailMaxPixelSize: longestEdge(width: width, height: height, maxPixels: maxPixels),
        ]
        guard let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else {
            return nil
        }
        let output = NSMutableData()
        guard let destination = CGImageDestinationCreateWithData(output, UTType.jpeg.identifier as CFString, 1, nil) else {
            return nil
        }
        CGImageDestinationAddImage(destination, image, [kCGImageDestinationLossyCompressionQuality: quality] as CFDictionary)
        return CGImageDestinationFinalize(destination) ? output as Data : nil
    }

    /// The longest edge that keeps `width × height` within `maxPixels` (the photo's own edge when it already fits).
    static func longestEdge(width: Int, height: Int, maxPixels: Int) -> Int {
        let longest = max(width, height)
        guard width * height > maxPixels else {
            return longest
        }
        let scale = (Double(maxPixels) / Double(width * height)).squareRoot()
        return Int((Double(longest) * scale).rounded(.down))
    }
}
