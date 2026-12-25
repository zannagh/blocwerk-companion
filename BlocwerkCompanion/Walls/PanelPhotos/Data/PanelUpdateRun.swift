import Foundation

/// The instance's panel update (`GET /api/walls/{w}/refresh/{run}`), as far as the app reads it.
struct PanelUpdateRun: Codable, Hashable, Sendable {
    let id: UUID
    var status: Int
    var photos: [PanelRunPhoto]
    var videos: [PanelRunVideo]
    var picks: [PanelChoice]
    var error: String?
    /// It starts the wall over; absent from an older server's answer.
    var fullRevision: Bool?

    static let uploading = 0
    static let sorting = 1
    static let readyToStart = 2
    static let failed = 7
    static let discarded = 8

    /// Nobody has put anything in it yet.
    var isFresh: Bool {
        status == Self.uploading && photos.isEmpty && videos.isEmpty
    }
}
