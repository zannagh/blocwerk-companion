import Foundation
import Synchronization
import Testing
@testable import Blocwerk

struct APIClientTests {
    @Test func sendsTheKeyAsABearerToken() async throws {
        let (session, base) = StubURLProtocol.session { _ in (204, Data()) }
        let client = APIClient(baseURL: base, authorizer: BearerAuthorizer(key: "bwk_abc"), session: session)

        try await client.send("api/v1/me/api-key", method: "DELETE")

        let request = try #require(StubURLProtocol.recorded(for: base).first)
        #expect(request.value(forHTTPHeaderField: "Authorization") == "Bearer bwk_abc")
        #expect(request.httpMethod == "DELETE")
        #expect(request.url?.path() == "/api/v1/me/api-key")
    }

    @Test func reportsA401AndThrows() async throws {
        let (session, base) = StubURLProtocol.session { _ in (401, Data()) }
        let calls = Mutex(0)
        var client = APIClient(baseURL: base, authorizer: BearerAuthorizer(key: "bwk_abc"), session: session)
        client.onUnauthorized = { calls.withLock { $0 += 1 } }

        await #expect(throws: APIError.unauthorized) {
            _ = try await client.account()
        }
        #expect(calls.withLock { $0 } == 1)
    }

    @Test func otherErrorsDoNotSignOut() async throws {
        let (session, base) = StubURLProtocol.session { _ in (500, Data()) }
        let calls = Mutex(0)
        var client = APIClient(baseURL: base, session: session)
        client.onUnauthorized = { calls.withLock { $0 += 1 } }

        await #expect(throws: APIError.status(500)) {
            _ = try await client.account()
        }
        #expect(calls.withLock { $0 } == 0)
    }

    @Test func decodesTheAccount() async throws {
        let json = #"{"id":"6f1c1a52-6d55-4bb4-9b39-1f0f7d1b8a10","displayName":"Alex","email":null,"avatarUrl":"/api/v1/me/avatar","keyName":"iPhone: Alex"}"#
        let (session, base) = StubURLProtocol.session { _ in (200, Data(json.utf8)) }
        let account = try await APIClient(baseURL: base, session: session).account()

        #expect(account.displayName == "Alex")
        #expect(account.email == nil)
        #expect(account.avatarUrl == "/api/v1/me/avatar")
        #expect(account.keyName == "iPhone: Alex")
        #expect(account.topLoggerImport == nil)
        #expect(account.offersTopLoggerImport)
    }

    @Test func decodesTheTopLoggerImportFlag() async throws {
        let json = #"{"id":"6f1c1a52-6d55-4bb4-9b39-1f0f7d1b8a10","displayName":"Alex","email":null,"avatarUrl":null,"keyName":"k","topLoggerImport":false}"#
        let (session, base) = StubURLProtocol.session { _ in (200, Data(json.utf8)) }
        let account = try await APIClient(baseURL: base, session: session).account()

        #expect(account.topLoggerImport == false)
        #expect(!account.offersTopLoggerImport)
    }

    @Test func aQueryStaysAQuery() throws {
        let base = try #require(URL(string: "https://x.test"))
        let url = APIClient.url(for: "/api/v1/users/abc?windowDays=90&groupBy=Week", on: base)
        #expect(url.path() == "/api/v1/users/abc")
        #expect(url.query() == "windowDays=90&groupBy=Week")
    }

    @Test func oddPathsNeverCrash() throws {
        let base = try #require(URL(string: "https://x.test/sub"))
        #expect(APIClient.url(for: "/a/b", on: base).path() == "/sub/a/b")
        #expect(APIClient.url(for: "/a?", on: base).query() == nil)
        #expect(APIClient.url(for: "?x=1", on: base).query() == "x=1")
        #expect(APIClient.url(for: "", on: base).host() == "x.test")
        #expect(APIClient.url(for: "/a b?q=a%20b", on: base).query() == "q=a%20b")
        #expect(APIClient.url(for: "/a?q=1?2", on: base).query() == "q=1?2")
    }

    @Test(arguments: [
        ("a=b c", "a=b%20c"), ("a=ü", "a=%C3%BC"), ("a=%zz", "a=%25zz"), ("a=1#part", "a=1"), ("#part", nil),
        ("a=b%20c&d=1+2", "a=b%20c&d=1+2")
    ])
    func aBadlyEncodedQueryNeverCrashes(sent: String, asked: String?) throws {
        let base = try #require(URL(string: "https://x.test"))
        let url = APIClient.url(for: "/a?" + sent, on: base)
        #expect(url.path() == "/a")
        #expect(url.query() == asked)
    }
}
