import Foundation
import Testing
@testable import Blocwerk

/// The HTTP source against `docs/companion-api.md`: the device key's routes and statuses.
@Suite(.serialized)
struct HTTPWallDataSourceTests {
    private struct DeviceKey: RequestAuthorizing {
        func authorize(_ request: URLRequest) async throws -> URLRequest {
            var request = request
            request.setValue("Bearer bwk_test", forHTTPHeaderField: "Authorization")
            return request
        }
    }

    private func source() -> HTTPWallDataSource {
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        return HTTPWallDataSource(
            baseURL: URL(string: "https://blocwerk.example")!, authorizer: DeviceKey(),
            session: StubURLProtocol.session(), store: ShaFileStore(folder: folder))
    }

    @Test func listsTheWallsInTheServersOrder() async throws {
        let sha = String(repeating: "b", count: 64)
        let body = """
            [{"id":"5c97d764-de30-4729-876a-057113711c6a","name":"Zeta","memberCount":2,"hasPhoto":true,"photoSha":"\(sha)"},
             {"id":"6fd7fe28-6c22-4633-898a-1ffacbee0399","name":"Alpha","memberCount":1,"hasPhoto":false,"photoSha":null}]
            """
        StubURLProtocol.requests = []
        StubURLProtocol.responses = ["/api/v1/me/walls": (200, Data(body.utf8))]
        let walls = try await source().wallSummaries()
        #expect(walls.map(\.name) == ["Zeta", "Alpha"])
        #expect(walls[0].photoSha == sha && walls[1].photoSha == nil)
        #expect(walls.map(\.countText) == ["2 members", "1 member"])
        #expect(StubURLProtocol.requests.first?.value(forHTTPHeaderField: "Authorization") == "Bearer bwk_test")
    }

    @Test func readsTheMarksFromTheDeviceRoute() async throws {
        let wallId = WallFixtureIDs.wide
        let id = WallPaths.id(wallId)
        let fixtures = FixtureWallDataSource()
        let index = try #require(try await fixtures.fetch(WallPaths.index(wallId)))
        let decoded = try DocumentDecoder.decode(DataDocumentIndex.self, from: index)
        var responses: [String: (Int, Data)] = ["/api/walls/\(id)/docs": (200, index)]
        for kind in DataDocumentKind.allCases {
            if let sha = decoded.sha(of: kind) {
                let path = WallPaths.document(wallId, kind: kind, sha: sha)
                responses[path] = (200, try #require(try await fixtures.fetch(path)))
            }
        }
        responses["/api/v1/me/walls/\(id)/mine"] = (200, try #require(try await fixtures.fetch(WallPaths.mine(wallId))))
        StubURLProtocol.responses = responses
        let wall = try await source().wall(wallId)
        #expect(wall.mine.tick(for: WallFixtureIDs.pinky)?.attempts == 1)
    }

    @Test func tellsARefusedKeyFromAHiddenWall() async {
        StubURLProtocol.responses = ["/api/v1/me/walls": (401, Data())]
        await #expect(throws: WallDataError.unauthorized) { try await source().wallSummaries() }
        let wallId = UUID()
        StubURLProtocol.responses = [WallPaths.index(wallId): (403, Data())]
        await #expect(throws: WallDataError.notFound(WallPaths.index(wallId))) { try await source().wall(wallId) }
    }
}
