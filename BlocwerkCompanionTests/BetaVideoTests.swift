import Foundation
import Synchronization
import Testing
@testable import Blocwerk

@MainActor
struct BetaVideoTests {
    private let wall = UUID(uuidString: "5C97D764-DE30-4729-876A-057113711C6A")!
    private let boulder = UUID(uuidString: "745CF9E7-78CD-40B7-BC70-6CE9F2E76E8E")!
    private let videoId = "6b1b0c2e-2222-4a6f-9c11-000000000001"

    private func list(hls: Bool = true, status: String = "Ready") -> String {
        """
        [{"id":"\(videoId)","uploadedByUserId":"6b1b0c2e-1111-4a6f-9c11-0000000000aa","uploaderName":"Alex","createdAt":"2026-11-01T10:00:00.5+00:00",
        "contentType":"video/mp4","sizeBytes":8000000,"encodingStatus":"\(status)","thumbnailSha":null,
        "videoUrl":"/api/v1/beta-videos/\(videoId)","hlsUrl":\(hls ? "\"/api/v1/beta-videos/\(videoId)/hls/master.m3u8\"" : "null"),
        "thumbnailUrl":"/api/v1/beta-videos/\(videoId)/thumbnail","mine":true}]
        """
    }

    private func service(_ handler: @escaping StubURLProtocol.Handler) -> (APIBetaVideoService, URL) {
        let (session, base) = StubURLProtocol.session(handler)
        return (APIBetaVideoService(client: APIClient(baseURL: base, authorizer: BearerAuthorizer(key: "bwk_k"), session: session)), base)
    }

    @Test func listsTheBouldersClipsFromTheDeviceRoute() async throws {
        let body = Data(list().utf8)
        let (service, base) = service { _ in (200, body) }
        let videos = try #require(try await service.videos(at: .wall(wall), boulderId: boulder))
        #expect(videos.count == 1)
        #expect(videos[0].mine)
        #expect(videos[0].title == "Beta by Alex")
        let request = try #require(StubURLProtocol.recorded(for: base).first)
        #expect(request.url?.path() == "/api/v1/walls/\(wall.uuidString.lowercased())/boulders/\(boulder.uuidString.lowercased())/beta-videos")
    }

    @Test func anInstanceThatCannotListHasNoStrip() async throws {
        let (service, _) = service { _ in (404, Data()) }
        #expect(try await service.videos(at: .wall(wall), boulderId: boulder) == nil)
        let model = BetaVideosModel()
        await model.load(at: .wall(wall), boulderId: boulder, from: service)
        #expect(!model.isAvailable)
        #expect(model.videos.isEmpty)
    }

    @Test func aFailedListHidesTheStripNotThePage() async {
        let (service, _) = service { _ in (500, Data()) }
        let model = BetaVideosModel()
        await model.load(at: .wall(wall), boulderId: boulder, from: service)
        #expect(!model.isAvailable)
    }

    @Test func aLadderPlaysThroughHlsWithTheKeyOnTheAsset() async throws {
        let body = Data(list().utf8)
        let (service, base) = service { request in
            let path = request.url?.path() ?? ""
            if path.hasSuffix("master.m3u8") {
                return (200, Data("#EXTM3U\n#EXT-X-STREAM-INF:BANDWIDTH=1\nv0/index.m3u8\n".utf8))
            }
            if path.hasSuffix("index.m3u8") {
                return (200, Data("#EXTM3U\nseg0.ts\n#EXT-X-ENDLIST\n".utf8))
            }
            return (200, body)
        }
        let video = try #require(try await service.videos(at: .wall(wall), boulderId: boulder)?.first)
        let playback = try await service.playback(of: video)
        let fetched = StubURLProtocol.recorded(for: base).map { $0.url?.path() ?? "" }
        #expect(fetched.contains { $0.hasSuffix("/hls/master.m3u8") } && fetched.contains { $0.hasSuffix("/v0/index.m3u8") })
        #expect(playback.usesLadder)
        #expect(playback.url.path() == "/api/v1/beta-videos/\(videoId)/hls/master.m3u8")
        #expect(playback.url.host() == base.host())
        #expect(playback.headers["Authorization"] == "Bearer bwk_k")
        let asset = BetaPlayer.asset(for: playback)
        #expect(asset.url == playback.url)
    }

    @Test func withoutALadderTheFilePlays() async throws {
        let body = Data(list(hls: false).utf8)
        let (service, _) = service { _ in (200, body) }
        let video = try #require(try await service.videos(at: .wall(wall), boulderId: boulder)?.first)
        let playback = try await service.playback(of: video)
        #expect(!playback.usesLadder)
        #expect(playback.url.path() == "/api/v1/beta-videos/\(videoId)")
    }

    @Test func aLinkToAnotherHostIsNeverFollowedWithTheKey() throws {
        let base = try #require(URL(string: "https://blocwerk.app"))
        #expect(APIBetaVideoService.resolve("https://evil.example/x.m3u8", on: base) == base)
        #expect(APIBetaVideoService.resolve("/api/v1/beta-videos/x", on: base).path() == "/api/v1/beta-videos/x")
        #expect(APIBetaVideoService.resolve("https://blocwerk.app/api/v1/beta-videos/x", on: base).path() == "/api/v1/beta-videos/x")
    }

    @Test func onlyReadyAndFailedClipsPlay() throws {
        func video(_ status: String) throws -> BetaVideo {
            try DocumentDecoder.decode([BetaVideo].self, from: Data(list(status: status).utf8))[0]
        }
        #expect(try video("Ready").isPlayable)
        #expect(try video("Failed").isPlayable)
        #expect(try video("Failed").failedToOptimize)
        #expect(try !video("Pending").isPlayable)
        #expect(try !video("Processing").isPlayable)
    }

    @Test func theOriginIsSchemeHostAndPort() throws {
        let base = try #require(URL(string: "https://blocwerk.app"))
        #expect(APIBetaVideoService.resolve("https://blocwerk.app:8443/x", on: base) == base)
        #expect(APIBetaVideoService.resolve("http://blocwerk.app/x", on: base) == base)
        #expect(APIBetaVideoService.resolve("https://blocwerk.app/x", on: base).path() == "/x")
    }

    @Test func aLadderWithOnlyOwnAddressesPasses() async throws {
        let master = try #require(URL(string: "https://x.test/api/v1/beta-videos/a/hls/master.m3u8"))
        let playlists = [
            "master.m3u8": "#EXTM3U\n#EXT-X-STREAM-INF:BANDWIDTH=1\nv0/index.m3u8\n#EXT-X-MEDIA:URI=\"audio/index.m3u8\"\n",
            "v0/index.m3u8": "#EXTM3U\n#EXT-X-MAP:URI=\"init.mp4\"\nseg0.ts\nseg1.ts\n#EXT-X-ENDLIST\n",
            "audio/index.m3u8": "#EXTM3U\naudio0.aac\n",
        ]
        try await HLSPlaylistGuard.validate(master: master) { url in
            let name = url.path().replacingOccurrences(of: "/api/v1/beta-videos/a/hls/", with: "")
            return try #require(playlists[name])
        }
    }

    @Test func aPlaylistPointingElsewhereIsRefused() async throws {
        let master = try #require(URL(string: "https://x.test/hls/master.m3u8"))
        for bad in ["https://evil.example/seg.ts", "http://x.test/seg.ts", "https://x.test:8443/seg.ts", "//evil.example/seg.ts"] {
            await #expect(throws: HLSPlaylistGuard.Failure.self) {
                try await HLSPlaylistGuard.validate(master: master) { _ in "#EXTM3U\n\(bad)\n" }
            }
        }
        await #expect(throws: HLSPlaylistGuard.Failure.self) {
            try await HLSPlaylistGuard.validate(master: master) { _ in "#EXTM3U\n#EXT-X-KEY:METHOD=AES-128,URI=\"https://evil.example/key\"\nseg.ts\n" }
        }
    }

    @Test func aLadderOfEndlessPlaylistsStops() async throws {
        let master = try #require(URL(string: "https://x.test/hls/master.m3u8"))
        let counter = Mutex(0)
        await #expect(throws: HLSPlaylistGuard.Failure.tooManyPlaylists) {
            try await HLSPlaylistGuard.validate(master: master) { _ in
                let next = counter.withLock { value -> Int in value += 1; return value }
                return "#EXTM3U\np\(next)a.m3u8\np\(next)b.m3u8\n"
            }
        }
    }

    @Test func aPlaylistsReferencesAreItsUriLinesAndAttributes() {
        let text = "#EXTM3U\n#EXT-X-VERSION:6\n#EXT-X-MAP:URI=\"init.mp4\",BYTERANGE=\"1@0\"\n\nseg.ts\n  seg2.ts  \n"
        #expect(HLSPlaylistGuard.references(in: text) == ["init.mp4", "seg.ts", "seg2.ts"])
    }

    @Test func aCancelledRequestIsNotAFailure() async {
        let model = BetaVideosModel()
        await model.load(at: .wall(wall), boulderId: boulder, from: ThrowingBetaService(error: URLError(.cancelled)))
        guard case .loading = model.state else {
            Issue.record("a cancelled load changed the state")
            return
        }
        await model.load(at: .wall(wall), boulderId: boulder, from: ThrowingBetaService(error: URLError(.notConnectedToInternet)))
        #expect(model.failure == "The beta videos could not be loaded. Check your connection and try again.")
        #expect(!model.isAvailable)
    }
}

private struct ThrowingBetaService: BetaVideoService {
    let error: any Error
    var cacheIdentity: String { "throwing" }
    func videos(at place: BoulderPlace, boulderId: UUID) async throws -> [BetaVideo]? { throw error }
    func playback(of video: BetaVideo) async throws -> BetaPlayback { throw error }
}
