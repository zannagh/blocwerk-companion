import Foundation

/// A boulder's beta clips on one instance (`APIBetaVideoService`) or as samples (`FixtureBetaVideoService`).
protocol BetaVideoService: Sendable {
    var cacheIdentity: String { get }

    /// The boulder's clips, newest first; nil when the instance cannot list them (an older server, a wall the reader
    /// is not on).
    func videos(at place: BoulderPlace, boulderId: UUID) async throws -> [BetaVideo]?

    /// How to play `video`, signed with the device key.
    func playback(of video: BetaVideo) async throws -> BetaPlayback

    /// The poster of a clip that has one at `thumbnailUrl` only; nil when there is none or it cannot be read.
    func poster(of video: BetaVideo) async -> Data?
}

extension BetaVideoService {
    func poster(of video: BetaVideo) async -> Data? {
        nil
    }
}
