import Foundation

/// What the instance accepts, so the app can say no before sending a gigabyte.
enum UploadLimits {
    static let maxPhotoBytes: Int64 = 20 << 20
    static let maxClipBytes: Int64 = 1 << 30
    static let maxThumbnailBytes = 512 << 10
    /// The long side of a photo sent from the library, in pixels.
    static let photoLongSide: CGFloat = 4_096
}
