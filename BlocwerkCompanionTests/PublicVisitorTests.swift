import Foundation
import Synchronization
import Testing
@testable import Blocwerk

struct PublicVisitorTests {
    private let wall = UUID()
    private let boulder = UUID()

    private final class Log: Sendable {
        private let paths = Mutex<[String]>([])
        func add(_ path: String) { paths.withLock { $0.append(path) } }
        func count(suffix: String) -> Int { paths.withLock { $0.filter { $0.hasSuffix(suffix) }.count } }
        var all: [String] { paths.withLock { $0 } }
    }

    private func source(
        root: URL? = nil, _ answer: @escaping @Sendable (String, Int) -> (Int, Data)
    ) -> (PublicWallDataSource, URL, Log) {
        let log = Log()
        let (session, origin) = StubURLProtocol.session { request in
            let path = request.url?.path() ?? ""
            log.add(path)
            return answer(path, log.all.filter { $0 == path }.count)
        }
        return (PublicWallDataSource(wallId: wall, origin: origin, session: session, root: root), origin, log)
    }

    private func visitJSON(_ text: String = "tok-1_A", expires: Date = Date().addingTimeInterval(14_400)) -> Data {
        Data("{\"visit\":\"\(text)\",\"expiresAt\":\"\(ISO8601DateFormatter().string(from: expires))\"}".utf8)
    }

    @Test func authorsAsReceived() throws {
        let data = Data("""
            [{"author":{"name":"Mara K.","hidden":true,"avatarHandle":"h"},"skeleton":2},
             {"author":{"name":"Jo","hidden":false},"id":"\(UUID())","text":"Nice","at":"2026-12-11T12:02:00Z"}]
            """.utf8)
        let rows = try DocumentDecoder.decode([VisitorComment].self, from: data)
        #expect(rows[0].author.hidden && rows[0].isSkeleton && rows[0].skeletonWidth == 150)
        #expect(rows[1].author.avatarHandle == nil && rows[1].text == "Nice" && !rows[1].author.hidden)
        let clips = try DocumentDecoder.decode([VisitorClip].self, from: Data(
            "[{\"id\":\"\(UUID())\",\"author\":{\"name\":\"Jo\",\"hidden\":false},\"hasThumbnail\":false}]".utf8))
        #expect(clips.count == 1 && !clips[0].hasThumbnail)
    }

    @Test func theAuthorizerAllowsTheVisitorPathsAndNothingElse() async throws {
        let (source, origin, _) = source { _, _ in (200, Data()) }
        let client = source.http.client
        let clip = UUID()
        source.makeVisitor().videos.allow([clip])
        let base = "/api/walls/\(WallPaths.id(wall))"
        let allowed = [
            "\(base)/boulders/\(WallPaths.id(boulder))/visit", "\(base)/visits/tok/boulders/\(WallPaths.id(boulder))/comments",
            "\(base)/visits/tok/boulders/\(WallPaths.id(boulder))/videos", "\(base)/visits/tok/avatars/abc",
            "/api/beta-videos/\(WallPaths.id(clip))", "/api/beta-videos/\(WallPaths.id(clip))/thumbnail"
        ]
        for path in allowed {
            _ = try await client.authorizer.authorize(URLRequest(url: APIClient.url(for: path, on: origin)))
        }
        let refused = [
            "/api/walls/\(WallPaths.id(UUID()))/visits/tok/avatars/abc", "/api/v1/me/walls", "/api/v1/beta-videos/\(WallPaths.id(clip))",
            "/api/beta-videos/\(WallPaths.id(UUID()))", "/api/beta-videos/\(WallPaths.id(UUID()))/thumbnail",
            "\(allowed[0])?token=x", "/api/beta-videos/\(WallPaths.id(clip))?token=x"
        ]
        for path in refused {
            await #expect(throws: APIError.status(403)) {
                try await client.authorizer.authorize(URLRequest(url: APIClient.url(for: path, on: origin)))
            }
        }
        var post = URLRequest(url: APIClient.url(for: allowed[1], on: origin))
        post.httpMethod = "POST"
        await #expect(throws: APIError.status(405)) { try await client.authorizer.authorize(post) }
        await #expect(throws: APIError.status(403)) {
            try await client.authorizer.authorize(URLRequest(url: URL(string: "https://example.org\(allowed[4])")!))
        }
    }

    @Test func aReadSendsNoAccountAndNothingGoesToDisk() async throws {
        let root = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let (source, origin, _) = source(root: root) { path, _ in
            path.hasSuffix("/visit") ? (200, visitJSON()) : (200, Data("[]".utf8))
        }
        let visitor = source.makeVisitor()
        #expect(await visitor.comments(on: boulder) == [])
        #expect(await visitor.clips(on: boulder) == [])
        for request in StubURLProtocol.recorded(for: origin) {
            #expect(request.httpMethod == "GET")
            #expect(request.value(forHTTPHeaderField: "Authorization") == nil)
            #expect(request.value(forHTTPHeaderField: "Cookie") == nil)
        }
        let kept = (try? FileManager.default.contentsOfDirectory(atPath: root.path())) ?? []
        #expect(kept.allSatisfy { (try? FileManager.default.contentsOfDirectory(atPath: root.appending(path: $0).path()))?.isEmpty ?? true })
    }

    @Test func a404Or401HidesTheSections() async {
        for status in [404, 401] {
            let (source, _, _) = source { _, _ in (status, Data()) }
            let visitor = source.makeVisitor()
            #expect(await visitor.comments(on: boulder) == nil)
            #expect(await visitor.clips(on: boulder) == nil)
        }
        let (source, _, _) = source { path, _ in path.hasSuffix("/visit") ? (200, visitJSON()) : (404, Data()) }
        #expect(await source.makeVisitor().comments(on: boulder) == nil)
    }

    @Test func a429IsWaitedOutOnceThenGivesUp() async {
        let headers = ["Retry-After": "0"]
        let (session, origin) = StubURLProtocol.session(headers: headers) { _ in (429, Data()) }
        let source = PublicWallDataSource(wallId: wall, origin: origin, session: session)
        #expect(await source.makeVisitor().comments(on: boulder) == nil)
        #expect(StubURLProtocol.recorded(for: origin).count == 2)

        let (retrying, _, log) = self.source { path, count in
            if path.hasSuffix("/visit") {
                return count == 1 ? (429, Data()) : (200, visitJSON())
            }
            return (200, Data("[]".utf8))
        }
        var visitor = retrying.makeVisitor()
        visitor.longestWait = 0
        #expect(await visitor.comments(on: boulder) == [])
        #expect(log.count(suffix: "/visit") == 2)
    }

    @Test func aVisitIsNewOnEveryOpeningAndRenewedWhenItExpires() async {
        let clock = Mutex(Date())
        let (source, _, log) = source { path, _ in
            path.hasSuffix("/visit") ? (200, visitJSON(expires: Date().addingTimeInterval(14_400))) : (200, Data("[]".utf8))
        }
        let first = source.makeVisitor()
        _ = await first.comments(on: boulder)
        _ = await first.clips(on: boulder)
        #expect(log.count(suffix: "/visit") == 1)
        _ = await source.makeVisitor().comments(on: boulder)
        #expect(log.count(suffix: "/visit") == 2)

        let late = source.makeVisitor { clock.withLock { $0 } }
        _ = await late.comments(on: boulder)
        #expect(log.count(suffix: "/visit") == 3)
        clock.withLock { $0 = Date().addingTimeInterval(14_400 + 3_600) }
        _ = await late.comments(on: boulder)
        #expect(log.count(suffix: "/visit") == 4)
    }

    @Test func aVisitWithUnsafeTextIsNotUsed() async {
        let (source, _, log) = source { path, _ in
            path.hasSuffix("/visit") ? (200, visitJSON("a/b?c")) : (200, Data("[]".utf8))
        }
        #expect(await source.makeVisitor().comments(on: boulder) == nil)
        #expect(log.count(suffix: "/comments") == 0)
    }

    @MainActor
    @Test func aClipIsPlayedByTheRulesOfTheOtherReads() async throws {
        let id = UUID()
        let (source, origin, _) = source { path, _ in
            path.hasSuffix("/visit") ? (200, visitJSON())
                : (200, Data("[{\"id\":\"\(id)\",\"author\":{\"name\":\"Jo\",\"hidden\":false},\"hasThumbnail\":true}]".utf8))
        }
        let visitor = source.makeVisitor()
        let unlisted = VisitorClip(id: UUID(), author: VisitorAuthor(name: "x", hidden: false, avatarHandle: nil), hasThumbnail: true)
        #expect(await visitor.playback(of: unlisted) == nil)
        let clip = try #require(await visitor.clips(on: boulder)?.first)
        let playback = try #require(await visitor.playback(of: clip))
        #expect(playback.url.host() == origin.host())
        #expect(playback.url.path() == "/api/beta-videos/\(WallPaths.id(id))")
        #expect(playback.headers.isEmpty && playback.url.query == nil)
        #expect(BetaPlayer.asset(for: playback).url == playback.url)
    }

    @Test func theVisitsEndIsKnownSoTheListsCanBeReadAgain() async {
        let end = Date().addingTimeInterval(14_400)
        let (source, _, _) = source { path, _ in
            path.hasSuffix("/visit") ? (200, visitJSON(expires: end)) : (200, Data("[]".utf8))
        }
        let visitor = source.makeVisitor()
        #expect(await visitor.expiry(of: boulder) == nil)
        _ = await visitor.comments(on: boulder)
        let known = await visitor.expiry(of: boulder)
        #expect(abs((known ?? .distantPast).timeIntervalSince(end)) < 2)
    }

    @Test func theReportRowIsTheSameSignedOutAndSignedIn() {
        // It takes no account and sends nothing of the reader or the wall: it opens the instance's contact page.
        #expect(ReportProblemRow.path == "/support")
        let instance = URL(string: "https://blocwerk.app")!
        #expect(APIClient.url(for: ReportProblemRow.path, on: instance).absoluteString == "https://blocwerk.app/support")
    }
}
