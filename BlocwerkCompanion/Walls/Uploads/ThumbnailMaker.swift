import AVFoundation
import UIKit

/// A clip's poster frame, as the web makes one: a JPEG of at most 512 KB (the instance refuses more). Nil when no
/// frame could be read; the clip is then sent without one.
enum ThumbnailMaker {
    static func poster(for file: URL) async -> Data? {
        let generator = AVAssetImageGenerator(asset: AVURLAsset(url: file))
        generator.appliesPreferredTrackTransform = true
        generator.maximumSize = CGSize(width: 640, height: 640)
        guard let frame = try? await generator.image(at: CMTime(seconds: 0.5, preferredTimescale: 600)).image else {
            return nil
        }
        return jpeg(UIImage(cgImage: frame), maxBytes: UploadLimits.maxThumbnailBytes)
    }

    static func jpeg(_ image: UIImage, maxBytes: Int) -> Data? {
        for quality in [0.8, 0.6, 0.4, 0.25] {
            if let data = image.jpegData(compressionQuality: quality), data.count <= maxBytes {
                return data
            }
        }
        return nil
    }
}
