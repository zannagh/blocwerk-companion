import Foundation

/// One tile of `GET /api/v1/walls/{w}/gallery` (the server's `DeviceGalleryItem`): a snapshot, the wall's current
/// photo or an earlier one.
struct GalleryItemResponse: Decodable, Sendable {
    let id: UUID
    let source: GallerySource
    let contentType: String
    let sizeBytes: Int64
    let caption: String?
    let capturedAt: Date
    let sha: String?

    var image: GalleryDocumentImage {
        GalleryDocumentImage(
            id: id, sha: sha, type: contentType, bytes: sizeBytes, caption: caption, capturedAt: capturedAt, source: source)
    }
}
