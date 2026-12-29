import Foundation

struct APIBetaVideoService: BetaVideoService {
    let client: APIClient

    var cacheIdentity: String {
        WallCaches.partition(for: client.baseURL)
    }

    func videos(at place: BoulderPlace, boulderId: UUID) async throws -> [BetaVideo]? {
        try await client.getOptional(Self.listPath(at: place, boulderId: boulderId))
    }

    /// Only a path on the instance is read: it is added to the instance's address, so the key goes nowhere else.
    func poster(of video: BetaVideo) async -> Data? {
        guard let path = video.thumbnailUrl, path.hasPrefix("/"), !path.hasPrefix("//") else {
            return nil
        }
        return try? await client.send(path, method: "GET")
    }

    func playback(of video: BetaVideo) async throws -> BetaPlayback {
        let ladder = video.hlsUrl
        let path = ladder ?? video.videoUrl
        var request = URLRequest(url: Self.resolve(path, on: client.baseURL))
        request.identifyApp()
        let signed = try await client.authorizer.authorize(request)
        guard let url = signed.url, SameOriginRedirects.allows(from: client.baseURL, to: url) else {
            throw URLError(.badURL)
        }
        if ladder != nil {
            try await HLSPlaylistGuard.validate(master: url) { try await fetchPlaylist($0, headers: signed.allHTTPHeaderFields ?? [:]) }
        }
        return BetaPlayback(url: url, headers: signed.allHTTPHeaderFields ?? [:], usesLadder: ladder != nil)
    }

    private func fetchPlaylist(_ url: URL, headers: [String: String]) async throws -> String {
        var request = URLRequest(url: url)
        headers.forEach { request.setValue($1, forHTTPHeaderField: $0) }
        let (data, response) = try await client.session.data(for: request, delegate: SameOriginRedirects())
        UpdateRequiredSignal.observe(status: (response as? HTTPURLResponse)?.statusCode ?? 0, body: data)
        guard (response as? HTTPURLResponse)?.statusCode == 200, let text = String(data: data, encoding: .utf8) else {
            throw URLError(.badServerResponse)
        }
        return text
    }

    static func listPath(at place: BoulderPlace, boulderId: UUID) -> String {
        "\(place.path(of: boulderId))/beta-videos"
    }

    /// A path the instance sent, as an address on that instance (same scheme, host and port). A link anywhere else is
    /// never followed: the key would go with it.
    static func resolve(_ path: String, on base: URL) -> URL {
        guard let url = URL(string: path, relativeTo: base)?.absoluteURL, SameOriginRedirects.allows(from: base, to: url) else {
            return base
        }
        return url
    }
}
