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

    @Test func keepsItsCacheApartFromAnAccount() async throws {
        let root = Self.folder()
        let (session, base) = served(try await WallFixtureResponses.documents(for: WallFixtureIDs.wide))
        let account = Self.account(root: root, base: base)
        let index = WallPaths.index(WallFixtureIDs.wide)
        // The account on the same instance has its own copy of a document the demo reads too.
        account.store.save(Data("account".utf8), for: "index-account")
        let demo = source(root: root, session: session, base: base)
        _ = try await demo.wall(WallFixtureIDs.wide)
        #expect(demo.savedWallCount() == 1)
        #expect(demo.savedCopy(index) != nil)
        // What the demo read is not in the account's cache, and clearing the demo leaves the account's.
        #expect(account.savedWallCount() == 1)
        #expect(account.savedCopy(index) == nil)
        demo.clearSaved()
        #expect(demo.savedWallCount() == 0)
        #expect(account.store.data(for: "index-account") == Data("account".utf8))
        #expect(demo.isReadOnly)
        #expect(!account.isReadOnly)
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

    /// An account signed in on `base`, its cache under `root` beside the demo's.
    private static func account(root: URL, base: URL) -> HTTPWallDataSource {
        let partition = WallCaches.partition(for: base)
        return HTTPWallDataSource(
            client: APIClient(baseURL: base, authorizer: BearerAuthorizer(key: "bwk_x"), session: OfflineURLProtocol.session()),
            store: WallCaches.store("wall-documents/\(partition)", root: root),
            scanStore: WallCaches.store("scan-files/\(partition)", root: root))
    }

    private static func folder() -> URL {
        FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
    }
}
