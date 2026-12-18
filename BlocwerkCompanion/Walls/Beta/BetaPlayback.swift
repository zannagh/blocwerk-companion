import Foundation

/// What a player needs for one clip: the URL (the HLS playlist when there is a ladder, else the file) and the
/// headers every request of the asset carries, so the playlist's relative segments are signed too.
struct BetaPlayback: Equatable, Sendable {
    let url: URL
    let headers: [String: String]
    let usesLadder: Bool
    /// A visitor's clip: the player sends no cookies either.
    var sendsNoCookies = false
}
