import Foundation
import Testing
@testable import Blocwerk

/// `GET /api/v1/demo` as the server's `docs/companion-api.md` ("Demo wall") describes it.
struct DemoAPITests {
    static let wallId = UUID(uuidString: "0d6c1c2e-8f4b-4d5e-9a51-3f7b2c1d0e9a")!
    static let body = Data("""
        {"wallId":"\(WallPaths.id(wallId))","name":"The Attic · Demo","readToken":"rt_abc",
         "updatedAt":"2026-12-11T17:42:03.1234567+00:00"}
        """.utf8)

    @Test func findsTheDemoWithNoCredential() async throws {
        let (session, base) = StubURLProtocol.session { request in
            request.url?.path() == DemoAPI.path ? (200, Self.body) : (404, Data())
        }
        let demo = try #require(try await DemoAPI(instance: base, session: session).demoWall())
        #expect(demo.wallId == Self.wallId)
        #expect(demo.name == "The Attic · Demo")
        #expect(demo.readToken == "rt_abc")
        #expect(demo.updatedAt == DocumentDecoder.parseDate("2026-12-11T17:42:03.1234567+00:00"))
        let request = try #require(StubURLProtocol.recorded(for: base).first)
        #expect(request.httpMethod == "GET")
        #expect(request.value(forHTTPHeaderField: "Authorization") == nil)
        #expect(request.value(forHTTPHeaderField: "Cookie") == nil)
    }

    @Test func saysThereIsNoDemoOnA404() async throws {
        let (session, base) = StubURLProtocol.session { _ in (404, Data()) }
        #expect(try await DemoAPI(instance: base, session: session).demoWall() == nil)
    }

    @Test func throwsWhenLimited() async throws {
        let (session, base) = StubURLProtocol.session(headers: ["Retry-After": "30"]) { _ in (429, Data()) }
        await #expect(throws: APIError.rateLimited(retryAfter: 30)) {
            try await DemoAPI(instance: base, session: session).demoWall()
        }
    }
}
