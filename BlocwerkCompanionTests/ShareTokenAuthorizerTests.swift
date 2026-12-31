import Foundation
import Testing
@testable import Blocwerk

/// The token goes only on the shared wall's own routes, and no credential goes anywhere.
struct ShareTokenAuthorizerTests {
    private let wallId = UUID()
    private let base = URL(string: "https://blocwerk.app")!

    private func authorized(_ path: String) async throws -> URLRequest {
        var request = URLRequest(url: APIClient.url(for: path, on: base))
        request.setValue("Bearer bwk_other", forHTTPHeaderField: "Authorization")
        return try await ShareTokenAuthorizer(wallId: wallId, token: "t/1", instance: base).authorize(request)
    }

    @Test func addsTheTokenOnTheWallsRoutes() async throws {
        let docs = try await authorized(WallPaths.index(wallId))
        #expect(docs.url?.query() == "token=t/1")
        #expect(docs.value(forHTTPHeaderField: "Authorization") == nil)
        let feed = try await authorized("/api/walls/\(WallPaths.id(wallId))/changes?after=12")
        let items = URLComponents(url: try #require(feed.url), resolvingAgainstBaseURL: false)?.queryItems
        #expect(items == [URLQueryItem(name: "after", value: "12"), URLQueryItem(name: "token", value: "t/1")])
    }

    @Test func leavesEverythingElseWithoutTokenOrKey() async throws {
        for path in [WallPaths.holdProductImage(UUID()), WallPaths.index(UUID()), WallPaths.mine(wallId), "/api/v1/demo"] {
            let request = try await authorized(path)
            #expect(request.url?.query() == nil)
            #expect(request.value(forHTTPHeaderField: "Authorization") == nil)
        }
    }

    @Test func findsTheWallUnderAPathPrefix() {
        #expect(ShareTokenAuthorizer.isWallRoute("/blocwerk/api/walls/\(WallPaths.id(wallId))/docs", wallId: wallId))
        #expect(!ShareTokenAuthorizer.isWallRoute("/api/walls/\(WallPaths.id(wallId))", wallId: wallId))
    }

    @Test func refusesEveryWrite() async throws {
        for method in ["POST", "PUT", "PATCH", "DELETE"] {
            var request = URLRequest(url: APIClient.url(for: WallPaths.index(wallId), on: base))
            request.httpMethod = method
            await #expect(throws: APIError.status(405)) {
                try await ShareTokenAuthorizer(wallId: wallId, token: "t", instance: base).authorize(request)
            }
        }
    }
}
