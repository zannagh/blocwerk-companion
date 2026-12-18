import Foundation
import Testing
@testable import Blocwerk

struct PublicWallsTests {
    @Test func directoryOnlyOnHostedInstance() {
        for address in ["https://blocwerk.app", "https://BLOCWERK.APP/", "https://blocwerk.app:443/"] {
            #expect(PublicWallsAPI(instance: URL(string: address)) != nil)
        }
        #expect(PublicWallsAPI(instance: nil) == nil)
        for address in [
            "http://blocwerk.app", "https://experimental.blocwerk.app", "https://blocwerk.app.example.org",
            "https://blocwerk.app@other.example", "https://other.example@blocwerk.app", "https://blocwerk.app:8443",
            "https://blocwerk.app/self-hosted", "https://gym.example.org", "https://localhost"
        ] {
            #expect(PublicWallsAPI(instance: URL(string: address)) == nil)
        }
    }

    @Test func discoveryHasItsOwnScope() async throws {
        let origin = PublicWallsAPI.origin
        let authorizer = PublicWallAuthorizer(origin: origin, scope: .directory)
        var request = URLRequest(url: APIClient.url(for: PublicWallsAPI.path, on: origin))
        request.setValue("Bearer private", forHTTPHeaderField: "Authorization")
        request.setValue("session=private", forHTTPHeaderField: "Cookie")
        let permitted = try await authorizer.authorize(request)
        #expect(permitted.value(forHTTPHeaderField: "Cookie") == nil)
        #expect(permitted.value(forHTTPHeaderField: "Authorization") == nil)
        #expect(!permitted.httpShouldHandleCookies)
        let wall = URLRequest(url: APIClient.url(for: WallPaths.index(UUID()), on: origin))
        await #expect(throws: APIError.status(403)) {
            try await authorizer.authorize(wall)
        }
        let write = Self.write(to: request.url!)
        await #expect(throws: APIError.status(405)) {
            try await authorizer.authorize(write)
        }
    }

    private static func write(to url: URL) -> URLRequest {
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        return request
    }

    @Test func discoveryKeepsTheServersOrderAndNames() throws {
        let first = UUID()
        let second = UUID()
        let sha = String(repeating: "ab", count: 32)
        let data = Data("""
            {"walls":[{"id":"\(first)","name":"Zürich · North","photoSha":"\(sha)"},{"id":"\(second)","name":"Attic"}],
             "nextPage":1}
            """.utf8)
        let page = try DocumentDecoder.decode(PublicWallsPage.self, from: data)
        #expect(page.walls.map(\.id) == [first, second])
        #expect(page.walls.map(\.name) == ["Zürich · North", "Attic"])
        #expect(page.walls.map(\.photoSha) == [sha, nil])
        #expect(page.nextPage == 1)
    }

    @Test func switchedOffInstanceHasNoList() async throws {
        let (session, origin) = StubURLProtocol.session { _ in (404, Data()) }
        let api = try #require(PublicWallsAPI(instance: PublicWallsAPI.origin, origin: origin, session: session))
        #expect(try await api.walls() == nil)
    }

    @Test func theListIsFollowedPageByPageAndBounded() async throws {
        let (session, origin) = StubURLProtocol.session { request in
            let page = Int(URLComponents(url: request.url!, resolvingAgainstBaseURL: false)?.queryItems?.first?.value ?? "0")!
            let body = "{\"walls\":[{\"id\":\"\(UUID())\",\"name\":\"Wall \(page)\"}],\"nextPage\":\(page + 1)}"
            return (200, Data(body.utf8))
        }
        let api = try #require(PublicWallsAPI(instance: PublicWallsAPI.origin, origin: origin, session: session))
        let walls = try #require(try await api.walls())
        #expect(StubURLProtocol.recorded(for: origin).count == PublicWallsAPI.maxPages)
        #expect(walls.map(\.name) == (0..<PublicWallsAPI.maxPages).map { "Wall \($0)" })
        let authorizer = PublicWallAuthorizer(origin: PublicWallsAPI.origin, scope: .directory)
        for query in ["page=3", "page=19"] {
            _ = try await authorizer.authorize(URLRequest(url: URL(string: "https://blocwerk.app\(PublicWallsAPI.path)?\(query)")!))
        }
        for query in ["page=x", "page=100", "limit=5", "page=1&token=a"] {
            await #expect(throws: APIError.status(403)) {
                try await authorizer.authorize(URLRequest(url: URL(string: "https://blocwerk.app\(PublicWallsAPI.path)?\(query)")!))
            }
        }
    }

    @Test func closingAWallOrLosingItClearsEverythingKept() async throws {
        let id = WallFixtureIDs.wide
        let documents = try await WallFixtureResponses.documents(for: id)
        nonisolated(unsafe) var isPublic = true
        let (session, origin) = StubURLProtocol.session { request in
            guard isPublic else {
                return (404, Data())
            }
            return documents[request.url?.path() ?? ""].map { (200, $0) } ?? (404, Data())
        }
        let root = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let source = PublicWallDataSource(wallId: id, origin: origin, session: session, root: root)
        let photos = WallCaches.images(partition: source.cacheIdentity, root: root)
        _ = try await source.wall(id)
        source.http.store.save(Data("old".utf8), for: "boulders-old.json")
        photos.save(Data("photo".utf8), for: "a-1")
        #expect(source.http.store.count(prefix: "") > 0)
        source.clearCache()
        #expect(source.http.store.count(prefix: "") == 0)
        #expect(photos.count(prefix: "") == 0)

        _ = try await source.wall(id)
        source.http.store.save(Data("old".utf8), for: "boulders-old.json")
        photos.save(Data("photo".utf8), for: "a-1")
        isPublic = false
        await #expect(throws: WallDataError.self) { try await source.wall(id) }
        #expect(source.http.store.count(prefix: "") == 0)
        #expect(photos.count(prefix: "") == 0)
    }

    @Test func browsingAndAttemptedWritesOnlySendWallReads() async throws {
        let id = WallFixtureIDs.wide
        let documents = try await WallFixtureResponses.documents(for: id)
        let (session, origin) = StubURLProtocol.session { request in
            documents[request.url?.path() ?? ""].map { (200, $0) } ?? (404, Data())
        }
        let root = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let source = PublicWallDataSource(wallId: id, origin: origin, session: session, root: root)
        let wall = try await source.wall(id)
        #expect(wall.holds?.holds.count == 6)
        #expect(!wall.hasMarks)
        #expect(source.isReadOnly)
        #expect(source.cacheIdentity != WallCaches.partition(for: origin))
        #expect(source.cacheIdentity != WallCaches.demoPartition(for: origin))
        #expect(try await source.fetch(WallPaths.mine(id)) == nil)
        #expect(try await source.fetch(WallPaths.index(UUID())) == nil)

        // Exercise the actual client exposed to adjacent services, including a write on an allowed read path.
        let client = try #require(source.instanceSource?.client)
        for method in ["POST", "PUT", "PATCH", "DELETE"] {
            await #expect(throws: APIError.status(405)) {
                try await client.send(WallPaths.index(id), method: method)
            }
        }
        for action in ["ticks", "comments", "likes", "uploads", "sync"] {
            await #expect(throws: APIError.status(405)) {
                try await client.send("/api/walls/\(WallPaths.id(id))/\(action)", method: "POST", body: Data())
            }
        }
        for path in [WallPaths.meWalls, WallPaths.mine(id), PublicWallsAPI.path, WallPaths.index(UUID())] {
            await #expect(throws: APIError.status(403)) {
                try await client.send(path, method: "GET")
            }
        }

        let requests = StubURLProtocol.recorded(for: origin)
        #expect(requests.count > 1)
        for request in requests {
            let url = try #require(request.url)
            #expect(documents[url.path()] != nil)
            #expect(request.httpMethod == "GET")
            #expect(url.query == nil)
            #expect(request.value(forHTTPHeaderField: "Authorization") == nil)
            #expect(request.value(forHTTPHeaderField: "Cookie") == nil)
        }
    }

    @Test func visitorCannotReadAnotherOriginOrAttachAToken() async throws {
        let id = UUID()
        let (session, origin) = StubURLProtocol.session { _ in (200, Data()) }
        let source = PublicWallDataSource(wallId: id, origin: origin, session: session)
        let client = source.http.client
        #expect(!client.followsSameOriginRedirects)
        let other = URL(string: "https://example.org")!
        let request = URLRequest(url: APIClient.url(for: WallPaths.index(id), on: other))
        await #expect(throws: APIError.status(403)) {
            try await client.authorizer.authorize(request)
        }
        await #expect(throws: APIError.status(403)) {
            try await client.send(WallPaths.index(id) + "?token=private", method: "GET")
        }
        #expect(StubURLProtocol.recorded(for: origin).isEmpty)
    }

    @Test func aPreviouslyPublicIndexIsNotAnOfflineGrant() async throws {
        let id = WallFixtureIDs.wide
        let documents = try await WallFixtureResponses.documents(for: id)
        let (session, origin) = StubURLProtocol.session { request in
            documents[request.url?.path() ?? ""].map { (200, $0) } ?? (404, Data())
        }
        let root = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let online = PublicWallDataSource(wallId: id, origin: origin, session: session, root: root)
        _ = try await online.wall(id)
        let offline = PublicWallDataSource(
            wallId: id, origin: origin, session: OfflineURLProtocol.session(), root: root)
        await #expect(throws: URLError.self) {
            try await offline.wall(id)
        }
    }

    @Test func visitorNamesAndSkeletonsAsReceived() throws {
        let data = Data("""
            [{"author":{"name":"Fern","hidden":true,"avatarHandle":"h1"},"skeleton":3},
             {"author":{"name":"A member","hidden":false},"id":"\(UUID())","text":"Try the left foot",
              "at":"2026-12-11T12:02:00Z"}]
            """.utf8)
        let rows = try DocumentDecoder.decode([VisitorComment].self, from: data)
        #expect(rows.map(\.author.name) == ["Fern", "A member"])
        #expect(rows.map(\.author.hidden) == [true, false])
        #expect(rows.map(\.isSkeleton) == [true, false])
        #expect(rows.map(\.text) == [nil, "Try the left foot"])
        #expect(rows[0].skeletonWidth == 220)
    }

    @MainActor
    @Test func visitorCannotFollowAnEditorOrProfileLink() {
        let id = UUID()
        let boulder = UUID()
        #expect(PublicWallBrowser.allows(.boulder(wallId: id, boulderId: boulder), on: id))
        #expect(!PublicWallBrowser.allows(.boulder(wallId: UUID(), boulderId: boulder), on: id))
        #expect(!PublicWallBrowser.allows(.editBoulder(wallId: id, boulderId: boulder), on: id))
        #expect(!PublicWallBrowser.allows(.wallSettings(id), on: id))
        #expect(!PublicWallBrowser.allows(.member(UUID(), wallId: id), on: id))
        let source = PublicWallDataSource(wallId: id)
        #expect(MarkQueues.writer(for: source) is UnsentMarkWriter)
        let gates = WallGates(isReadOnly: source.isReadOnly)
        #expect(!gates.showsClimberActions)
        #expect(!gates.acceptsComments(isDraft: false))
        #expect(!gates.isAdmin(true))
        #expect(!gates.linksProfiles)
    }
}
