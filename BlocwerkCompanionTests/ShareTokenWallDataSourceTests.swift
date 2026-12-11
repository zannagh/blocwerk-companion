import Foundation
import Testing
@testable import Blocwerk

/// The demo wall's reader: the share token on the wall's own routes, no key, its own cache, and nothing to write.
struct ShareTokenWallDataSourceTests {
    private let token = "demo-read-token"

    private func source(
        root: URL, session: URLSession, base: URL = URL(string: "https://blocwerk.app")!
    ) -> ShareTokenWallDataSource {
        ShareTokenWallDataSource(
            instance: base, wallId: WallFixtureIDs.wide, name: "The Attic · Demo", token: token, session: session,
            root: root)
    }

    private func served(_ responses: [String: Data]) -> (URLSession, URL) {
        StubURLProtocol.session { request in
            responses[request.url?.path() ?? ""].map { (200, $0) } ?? (404, Data())
        }
    }

    @Test func readsTheWallWithTheTokenAndNoKey() async throws {
        let (session, base) = served(try await WallFixtureResponses.documents(for: WallFixtureIDs.wide))
        let demo = source(root: Self.folder(), session: session, base: base)
        let wall = try await demo.wall(WallFixtureIDs.wide)
        #expect(wall.holds?.holds.count == 6)
        #expect(!wall.hasMarks)
        let requests = StubURLProtocol.recorded(for: base)
        #expect(!requests.isEmpty)
        for request in requests {
            let url = try #require(request.url)
            #expect(request.value(forHTTPHeaderField: "Authorization") == nil)
            let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems
            #expect(items == [URLQueryItem(name: "token", value: token)])
            #expect(url.path().hasPrefix("/api/walls/\(WallPaths.id(WallFixtureIDs.wide))/"))
        }
    }

    @Test func listsTheOneWallFromItsDocuments() async throws {
        let (session, base) = served(try await WallFixtureResponses.documents(for: WallFixtureIDs.wide))
        let list = try await source(root: Self.folder(), session: session, base: base).wallList()
        #expect(list.walls.map(\.id) == [WallFixtureIDs.wide])
        #expect(list.savedAt == nil)
    }

    @Test func asksNothingOutsideItsWall() async throws {
        let (session, base) = StubURLProtocol.session { _ in (200, Data("[]".utf8)) }
        let demo = source(root: Self.folder(), session: session, base: base)
        let other = UUID()
        await #expect(throws: WallDataError.notFound(WallPaths.index(other))) { try await demo.wall(other) }
        #expect(try await demo.fetch(WallPaths.meWalls) == nil)
        #expect(try await demo.fetch(WallPaths.mine(WallFixtureIDs.wide)) == nil)
        #expect(try await demo.fetch(WallPaths.index(other)) == nil)
        await #expect(throws: FeedError.refused(403)) { try await demo.myChanges(after: nil) }
        #expect(StubURLProtocol.recorded(for: base).isEmpty)
    }

    @Test func opensTheSavedWallOffline() async throws {
        let root = Self.folder()
        let (session, base) = served(try await WallFixtureResponses.documents(for: WallFixtureIDs.wide))
        _ = try await source(root: root, session: session, base: base).wall(WallFixtureIDs.wide)
        let offline = source(root: root, session: OfflineURLProtocol.session(), base: base)
        let wall = try await offline.wall(WallFixtureIDs.wide)
        #expect(wall.holds?.holds.count == 6)
        #expect(wall.savedAt != nil)
        #expect(offline.savedWallCount() == 1)
        offline.clearSaved()
        #expect(offline.savedWallCount() == 0)
        await #expect(throws: URLError.self) { try await offline.wall(WallFixtureIDs.wide) }
    }

    @Test func keepsItsCacheApartFromAnAccount() {
        let instance = URL(string: "https://blocwerk.app")!
        let demo = source(root: Self.folder(), session: .shared)
        #expect(demo.cacheIdentity == "demo@blocwerk.app")
        #expect(demo.cacheIdentity != WallCaches.partition(for: instance))
        #expect(WallCaches.demoPartition(for: URL(string: "http://LOCALHOST:5080")!) == "demo@localhost:5080")
        #expect(demo.isReadOnly)
        #expect(!HTTPWallDataSource(client: APIClient(baseURL: instance)).isReadOnly)
    }

    @MainActor
    @Test func servicesBesideTheWallGoToTheInstanceNeverToStubs() {
        let demo = source(root: Self.folder(), session: .shared)
        #expect(demo.instanceSource?.client.authorizer is ShareTokenAuthorizer)
        #expect(ActivityLogs.service(for: demo) is HTTPActivityLogService)
        #expect(VariantServices.service(for: demo) is HTTPVariantService)
        #expect(WallCards.service(for: demo) is HTTPWallCardsService)
        #expect(FixtureWallDataSource().instanceSource == nil)
    }

    private static func folder() -> URL {
        FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
    }
}
