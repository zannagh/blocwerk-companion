import Foundation

/// A wall's `gallery` document: the snapshots stored for it, newest first.
struct GalleryDocument: Codable, Hashable, Sendable {
    let v: Int
    let wallId: UUID
    let images: [GalleryDocumentImage]
}
