import Foundation

/// Sample clips for screenshots (`-bwWallFixtures YES`): they have no poster frame and nothing plays.
struct FixtureBetaVideoService: BetaVideoService {
    var cacheIdentity: String { "fixture" }

    func videos(at place: BoulderPlace, boulderId: UUID) async throws -> [BetaVideo]? {
        let now = Date(timeIntervalSince1970: 1_795_000_000)
        return [
            clip(1, "Alex Climber", "Ready", mine: true, at: now),
            clip(2, "Sam Sender", "Ready", mine: false, at: now.addingTimeInterval(-86_400)),
            clip(3, "Jo Crimper", "Processing", mine: false, at: now.addingTimeInterval(-3_600)),
        ]
    }

    func playback(of video: BetaVideo) async throws -> BetaPlayback {
        BetaPlayback(url: URL(string: "https://blocwerk.app\(video.videoUrl)")!, headers: [:], usesLadder: false)
    }

    private func clip(_ number: Int, _ name: String, _ status: String, mine: Bool, at date: Date) -> BetaVideo {
        let id = UUID(uuidString: String(format: "6B1B0C2E-2222-4A6F-9C11-%012d", number))!
        return BetaVideo(
            id: id, uploadedByUserId: UUID(), uploaderName: name, createdAt: date, contentType: "video/mp4",
            sizeBytes: 8_000_000, encodingStatus: status, thumbnailSha: nil,
            videoUrl: "/api/v1/beta-videos/\(id.uuidString.lowercased())", hlsUrl: nil, thumbnailUrl: nil, mine: mine)
    }
}
