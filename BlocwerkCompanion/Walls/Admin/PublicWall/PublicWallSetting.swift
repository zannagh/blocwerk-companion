import Foundation

/// The owner's "public wall" setting as the instance sends it (`GET /api/v1/walls/{w}/public`).
struct PublicWallSetting: Codable, Equatable, Sendable {
    /// The reader may change it: they own the wall, and it is not the demo.
    let available: Bool
    let isPublic: Bool
    /// False: public walls are switched off on the server, and the wall can only be made private. Absent from an older
    /// server, which then offers nothing at all.
    var switchedOn: Bool?
    /// Whether visitors see the leaderboard; absent from an older server, which cannot change it for the app.
    var leaderboardShown: Bool?
}
