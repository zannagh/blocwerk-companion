import Foundation

/// One snapshot of the gallery. Its photo is read as `/a/{sha}/{width}`.
struct GalleryDocumentImage: Codable, Hashable, Identifiable, Sendable {
    let id: UUID
    /// Nil for an image whose file is not stored.
    let sha: String?
    let type: String
    let bytes: Int64
    let caption: String?
    let capturedAt: Date

    /// What the lightbox and the grid call it.
    var title: String {
        caption ?? "Snapshot"
    }
}
