import ImageIO
import UIKit

/// A picked or taken wall photo as the create page sends it: JPEG under the web's 10 MB, with an ~800 px preview, all off
/// the main thread.
enum WallCreatePhotoPrep {
    nonisolated static let limit = 10 * 1024 * 1024
    nonisolated static let previewSide = 800

    /// A library photo's bytes.
    static func photo(from data: Data) async -> Result<WallCreatePhoto, WallCreatePhotoProblem> {
        await Task.detached(priority: .userInitiated) {
            encode { try PhotoUploadPrep.prepare(data, maxBytes: Int64(limit)) }
        }.value
    }

    /// The camera's photo, encoded here rather than on the main thread.
    static func photo(from image: UIImage) async -> Result<WallCreatePhoto, WallCreatePhotoProblem> {
        await Task.detached(priority: .userInitiated) {
            encode { try PhotoUploadPrep.prepare(image: image, maxBytes: Int64(limit)) }
        }.value
    }

    /// A preview of at most `previewSide` pixels on the long side, decoded straight to that size.
    nonisolated static func preview(of jpeg: Data) -> UIImage? {
        guard let source = CGImageSourceCreateWithData(jpeg as CFData, nil) else {
            return nil
        }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: previewSide,
        ]
        return CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary).map { UIImage(cgImage: $0) }
    }

    nonisolated private static func encode(_ make: () throws -> Data) -> Result<WallCreatePhoto, WallCreatePhotoProblem> {
        do {
            let jpeg = try make()
            return .success(WallCreatePhoto(jpeg: jpeg, preview: preview(of: jpeg)))
        } catch UploadPrepareError.photoTooLarge {
            return .failure(.tooLarge)
        } catch {
            return .failure(.unreadable)
        }
    }
}
