import Foundation

/// One tile of the gallery. Its photo is read as `/a/{sha}/{width}`.
struct GalleryDocumentImage: Codable, Hashable, Identifiable, Sendable {
    let id: UUID
    /// Nil for an image whose file is not stored.
    let sha: String?
    let type: String
    let bytes: Int64
    let caption: String?
    let capturedAt: Date
    /// Nil in the `gallery` document, which holds only snapshots.
    var source: GallerySource?

    var kind: GallerySource {
        source ?? .uploaded
    }

    /// How the question before its removal names it, in the lightbox's words.
    var titleAndDate: String {
        "\(title), \(GalleryFormat.dateTime(capturedAt))"
    }

    /// What the lightbox and the grid call it.
    var title: String {
        caption ?? kind.label
    }
}
