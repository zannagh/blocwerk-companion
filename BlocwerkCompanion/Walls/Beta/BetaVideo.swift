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
