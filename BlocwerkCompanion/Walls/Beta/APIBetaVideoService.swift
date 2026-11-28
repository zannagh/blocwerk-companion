import Foundation

struct APIBetaVideoService: BetaVideoService {
    let client: APIClient

    var cacheIdentity: String {
        WallCaches.partition(for: client.baseURL)
    }

    func videos(wallId: UUID, boulderId: UUID) async throws -> [BetaVideo]? {
        try await client.getOptional(Self.listPath(wallId: wallId, boulderId: boulderId))
    }

    func playback(of video: BetaVideo) async throws -> BetaPlayback {
        let ladder = video.hlsUrl
        let path = ladder ?? video.videoUrl
        let signed = try await client.authorizer.authorize(URLRequest(url: Self.resolve(path, on: client.baseURL)))
        guard let url = signed.url else {
            throw URLError(.badURL)
        }
        return BetaPlayback(url: url, headers: signed.allHTTPHeaderFields ?? [:], usesLadder: ladder != nil)
    }

    static func listPath(wallId: UUID, boulderId: UUID) -> String {
        "/api/v1/walls/\(WallPaths.id(wallId))/boulders/\(WallPaths.id(boulderId))/beta-videos"
    }

    /// A path the instance sent, as an address on that instance. A link to another host is never followed: the key
    /// would go with it.
    static func resolve(_ path: String, on base: URL) -> URL {
        guard let url = URL(string: path, relativeTo: base)?.absoluteURL, url.host() == base.host() else {
            return base
        }
        return url
    }
}
