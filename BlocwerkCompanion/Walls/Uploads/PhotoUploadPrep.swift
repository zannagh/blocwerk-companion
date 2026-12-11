import UIKit

/// A library photo as the instance takes it: JPEG (a HEIC photo is converted), at most 4096 px on the long side and
/// 20 MB. The instance strips location and other metadata itself.
enum PhotoUploadPrep {
    static func prepare(_ data: Data, maxBytes: Int64 = UploadLimits.maxPhotoBytes) throws -> Data {
        guard let image = UIImage(data: data) else {
            throw UploadPrepareError.notAnImage
        }
        return try prepare(image: image, maxBytes: maxBytes)
    }

    /// A photo already decoded (the camera's), shrunk and encoded the same way.
    static func prepare(image: UIImage, maxBytes: Int64 = UploadLimits.maxPhotoBytes) throws -> Data {
        guard image.size.width > 0, image.size.height > 0 else {
            throw UploadPrepareError.notAnImage
        }
        var longSide = min(UploadLimits.photoLongSide, max(image.size.width, image.size.height))
        for _ in 0..<4 {
            let scaled = resized(image, longSide: longSide)
            for quality in [0.9, 0.75, 0.6] {
                if let jpeg = scaled.jpegData(compressionQuality: quality), Int64(jpeg.count) <= maxBytes {
                    return jpeg
                }
            }
            longSide = (longSide * 0.7).rounded()
        }
        throw UploadPrepareError.photoTooLarge
    }

    static func resized(_ image: UIImage, longSide: CGFloat) -> UIImage {
        let scale = min(1, longSide / max(image.size.width, image.size.height))
        let size = CGSize(width: (image.size.width * scale).rounded(), height: (image.size.height * scale).rounded())
        let format = UIGraphicsImageRendererFormat.default()
        format.scale = 1
        return UIGraphicsImageRenderer(size: size, format: format).image { _ in
            image.draw(in: CGRect(origin: .zero, size: size))
        }
    }
}
