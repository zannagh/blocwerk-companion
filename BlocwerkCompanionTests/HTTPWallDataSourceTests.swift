import Foundation
import Synchronization
import Testing
@testable import Blocwerk

/// The HTTP source against `docs/companion-api.md`: the device key's routes, statuses and the per-instance cache.
struct HTTPWallDataSourceTests {
    private func source(
        _ handler: @escaping StubURLProtocol.Handler, onUnauthorized: @escaping @Sendable () async -> Void = {}
    ) -> (HTTPWallDataSource, URL) {
        let (session, base) = StubURLProtocol.session(handler)
        var client = APIClient(baseURL: base, authorizer: BearerAuthorizer(key: "bwk_test"), session: session)
        client.onUnauthorized = onUnauthorized
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        return (HTTPWallDataSource(client: client, store: ShaFileStore(folder: folder)), base)
    }

    @Test func listsTheWallsInTheServersOrder() async throws {
        let sha = String(repeating: "b", count: 64)
        let body = """
            [{"id":"5c97d764-de30-4729-876a-057113711c6a","name":"Zeta","memberCount":2,"hasPhoto":true,"photoSha":"\(sha)"},
             {"id":"6fd7fe28-6c22-4633-898a-1ffacbee0399","name":"Alpha","memberCount":1,"hasPhoto":false,"photoSha":null}]
            """
        let (http, base) = source { request in
            request.url?.path() == "/api/v1/me/walls" ? (200, Data(body.utf8)) : (404, Data())
        }
        let walls = try await http.wallSummaries()
        #expect(walls.map(\.name) == ["Zeta", "Alpha"])
        #expect(walls[0].photoSha == sha && walls[1].photoSha == nil)
        #expect(walls.map(\.countText) == ["2 members", "1 member"])
        let request = try #require(StubURLProtocol.recorded(for: base).first)
        #expect(request.value(forHTTPHeaderField: "Authorization") == "Bearer bwk_test")
    }

    @Test func readsTheWallAndTheMarksFromTheDeviceRoutes() async throws {
        let responses = try await Self.fixtureResponses(for: WallFixtureIDs.wide)
        let (http, _) = source { request in responses[request.url?.path() ?? ""].map { (200, $0) } ?? (404, Data()) }
        let wall = try await http.wall(WallFixtureIDs.wide)
        #expect(wall.mine.tick(for: WallFixtureIDs.pinky)?.attempts == 1)
        #expect(wall.holds?.holds.count == 6)
        #expect(wall.hasMarks)
    }

    @Test func keepsVerifiedDocumentsAndRejectsDamagedOnes() async throws {
        let good = Data(#"{"v":1}"#.utf8)
        let sha = HTTPWallDataSource.sha256(good)
        let wallId = UUID()
        let calls = Mutex(0)
        let (http, _) = source { _ in
            calls.withLock { $0 += 1 }
            return (200, good)
        }
        let path = WallPaths.document(wallId, kind: .holds, sha: sha)
        #expect(try await http.fetch(path) == good)
        #expect(try await http.fetch(path) == good)
        #expect(calls.withLock { $0 } == 1)
        let damaged = WallPaths.document(wallId, kind: .holds, sha: String(repeating: "c", count: 64))
        await #expect(throws: WallDataError.integrity(damaged)) { try await http.fetch(damaged) }
        #expect(http.store.data(for: HTTPWallDataSource.storeKey(for: damaged)!) == nil)
    }

    @Test func mapsTheStatuses() async throws {
        let signedOut = Mutex(false)
        let wallId = UUID()
        let (http, _) = source({ request in
            switch request.url?.path() {
            case WallPaths.index(wallId): (403, Data())
            case WallPaths.meWalls: (401, Data())
            default: (404, Data())
            }
        }, onUnauthorized: { signedOut.withLock { $0 = true } })
        #expect(try await http.fetch(WallPaths.mine(wallId)) == nil)
        await #expect(throws: WallDataError.notFound(WallPaths.index(wallId))) { try await http.wall(wallId) }
        await #expect(throws: WallDataError.unauthorized) { try await http.wallSummaries() }
        #expect(signedOut.withLock { $0 })
    }

    @MainActor
    @Test func partitionsTheCachePerInstance() {
        let a = WallCaches.partition(for: URL(string: "https://blocwerk.app")!)
        #expect(a == WallCaches.partition(for: URL(string: "https://BLOCWERK.app/")!))
        #expect(a != WallCaches.partition(for: URL(string: "https://experimental.blocwerk.app")!))
        let store = WallCaches.documents(for: URL(string: "https://clear.test")!)
        store.save(Data("x".utf8), for: "k")
        WallCaches.clear(for: URL(string: "https://clear.test")!, signingOut: LeavingReader())
        #expect(store.data(for: "k") == nil)
    }

    /// The fixture bodies of one wall, by the device route that serves them.
    private static func fixtureResponses(for wallId: UUID) async throws -> [String: Data] {
        let fixtures = FixtureWallDataSource()
        let index = try #require(try await fixtures.fetch(WallPaths.index(wallId)))
        let decoded = try DocumentDecoder.decode(DataDocumentIndex.self, from: index)
        var responses = [WallPaths.index(wallId): index]
        for kind in DataDocumentKind.allCases {
            if let sha = decoded.sha(of: kind) {
                let path = WallPaths.document(wallId, kind: kind, sha: sha)
                responses[path] = try #require(try await fixtures.fetch(path))
            }
        }
        responses[WallPaths.mine(wallId)] = try #require(try await fixtures.fetch(WallPaths.mine(wallId)))
        return responses
    }
}
