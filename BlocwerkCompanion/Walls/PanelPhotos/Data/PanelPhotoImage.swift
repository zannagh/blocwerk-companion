import ImageIO
import UIKit

/// Panel photos read from disk: small pictures for the screen, and the app's JPEG of a taken or picked photo.
enum PanelPhotoImage {
    /// The website's limit for a panel photo.
    static let maxBytes: Int64 = 10 << 20

    @concurrent
    static func thumbnail(_ url: URL, longSide: Int) async -> UIImage? {
        CGImageSourceCreateWithURL(url as CFURL, nil).flatMap { small($0, longSide: longSide) }.map { UIImage(cgImage: $0) }
    }

    /// A JPEG without location and other metadata. A very large photo is never decoded at its full size.
    @concurrent
    static func jpeg(_ data: Data) async throws -> Data {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              let image = small(source, longSide: Int(UploadLimits.photoLongSide))
        else {
            throw UploadPrepareError.notAnImage
        }
        let photo = UIImage(cgImage: image)
        for quality in [0.9, 0.75, 0.6] {
            if let jpeg = photo.jpegData(compressionQuality: quality), Int64(jpeg.count) <= maxBytes {
                return jpeg
            }
        }
        throw UploadPrepareError.photoTooLarge
    }

    /// The camera's photo as data, off the main thread.
    @concurrent
    static func data(_ image: UIImage) async -> Data? {
        image.jpegData(compressionQuality: 0.95)
    }

    /// Upright, and no larger than the photo is.
    static func small(_ source: CGImageSource, longSide: Int) -> CGImage? {
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: longSide,
        ]
        return CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
    }
}
