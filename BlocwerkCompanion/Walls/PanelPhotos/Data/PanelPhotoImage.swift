import ImageIO
import UIKit

/// Panel photos read from disk: small pictures for the screen, and the app's JPEG of a taken or picked photo.
enum PanelPhotoImage {
    /// The website's limit for a panel photo.
    static let maxBytes: Int64 = 10 << 20

    @concurrent
    static func thumbnail(_ url: URL, longSide: Int) async -> UIImage? {
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: longSide,
        ]
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
              let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
        else {
            return nil
        }
        return UIImage(cgImage: image)
    }

    /// A JPEG without location and other metadata.
    @concurrent
    static func jpeg(_ data: Data) async throws -> Data {
        try PhotoUploadPrep.prepare(data, maxBytes: maxBytes)
    }
}
