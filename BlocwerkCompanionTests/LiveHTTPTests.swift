import Foundation
import Testing
@testable import Blocwerk

/// The feed and the offline reads over the HTTP source.
struct LiveHTTPTests {
    private func source(store: ShaFileStore, _ handler: @escaping StubURLProtocol.Handler) -> (HTTPWallDataSource, URL) {
        let (session, base) = StubURLProtocol.session(handler)
        let client = APIClient(baseURL: base, authorizer: BearerAuthorizer(key: "bwk_test"), session: session)
        return (HTTPWallDataSource(client: client, store: store), base)
    }

    private func store() -> ShaFileStore {
        ShaFileStore(folder: FileManager.default.temporaryDirectory.appending(path: UUID().uuidString))
    }

    @Test func readsTheStreamAndTheCatchUp() async throws {
        let wallId = UUID()
        let body = "id: 1.1.1\ndata: {\"v\":1,\"cursor\":\"1.1.1\",\"kind\":\"comment.added\"}\n\nevent: bye\ndata: {}\n\n"
        let page = #"{"events":[],"next":"1.1.2","resync":true,"more":false}"#
        let (http, base) = source(store: store()) { request in
            request.url?.path().hasSuffix("/feed/stream") == true ? (200, Data(body.utf8)) : (200, Data(page.utf8))
        }
        var events: [SSEEvent] = []
        for try await event in http.stream(wallId: wallId, after: "1.1.0") {
            events.append(event)
        }
        #expect(events.map(\.type) == ["message", "bye"])
        let changes = try await http.changes(wallId: wallId, after: "1.1.0")
        #expect(changes.resync && changes.next == "1.1.2")
        let stream = try #require(StubURLProtocol.recorded(for: base).first)
        #expect(stream.value(forHTTPHeaderField: "Authorization") == "Bearer bwk_test")
        #expect(stream.value(forHTTPHeaderField: "Last-Event-ID") == "1.1.0")
        #expect(stream.url?.query() == "after=1.1.0")
    }

    @Test func mapsFeedRefusals() async {
        let (http, _) = source(store: store()) { _ in (403, Data()) }
        await #expect(throws: FeedError.refused(403)) { try await http.myChanges(after: nil) }
    }

    @Test func showsWhatWasSavedWhenOffline() async throws {
        let wallId = WallFixtureIDs.wide
        let saved = store()
        let (online, _) = source(store: saved) { request in
            guard let name = FixtureWallDataSource.fileName(for: request.url?.path() ?? ""),
                  let url = Bundle.main.url(forResource: name, withExtension: nil),
                  let data = try? Data(contentsOf: url)
            else {
                return (404, Data())
            }
            return (200, data)
        }
        let live = try await online.wall(wallId)
        #expect(live.savedAt == nil)
        let offline = HTTPWallDataSource(
            client: APIClient(baseURL: URL(string: "https://unreachable.invalid")!), store: saved)
        let read = try await offline.wall(wallId)
        #expect(read.savedAt != nil)
        #expect(read.wall.name == "Wide")
        #expect(read.mine.tick(for: WallFixtureIDs.pinky)?.attempts == 1)
        #expect(offline.savedWallCount() == 1)
        offline.clearSaved()
    }
}
