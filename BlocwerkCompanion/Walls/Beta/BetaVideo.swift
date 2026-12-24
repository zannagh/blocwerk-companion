import Foundation

/// One clip of `GET /api/v1/walls/{w}/boulders/{b}/beta-videos`, newest first.
struct BetaVideo: Codable, Hashable, Identifiable, Sendable {
    let id: UUID
    let uploadedByUserId: UUID
    let uploaderName: String
    let createdAt: Date
    let contentType: String
    let sizeBytes: Int64
    /// `Pending`, `Processing`, `Ready` or `Failed`.
    let encodingStatus: String
    /// The poster frame, read as `/a/{thumbnailSha}/640` on the wall's assets; nil without one.
    let thumbnailSha: String?
    /// The clip itself, relative to the instance (`/api/v1/beta-videos/{id}`).
    let videoUrl: String
    /// The HLS master playlist; nil until the clip has a ladder, then play `videoUrl`.
    let hlsUrl: String?
    let thumbnailUrl: String?
    /// The reader uploaded it, so the reader may delete it.
    let mine: Bool
    /// Where others do not see the reader's own clip as they might expect, the instance's sentence about it.
    var note: String? = nil

    /// What the instance sends for somebody else's clip in a gym's section.
    static let nobody = UUID(uuidString: "00000000-0000-0000-0000-000000000000")!

    /// Whom a report may offer to block; nil where the reader may not know who it is.
    var uploader: ReportAuthor? {
        uploadedByUserId == Self.nobody ? nil : ReportAuthor(id: uploadedByUserId, name: uploaderName)
    }

    /// Ready plays the normalized rendition; Failed plays the original (it played before, so it still must).
    var isPlayable: Bool {
        encodingStatus == "Ready" || encodingStatus == "Failed"
    }

    var failedToOptimize: Bool {
        encodingStatus == "Failed"
    }

    var title: String {
        "Beta by \(uploaderName)"
    }
}
