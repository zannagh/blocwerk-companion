import Foundation
import Synchronization
import Testing
@testable import Blocwerk

/// An instance that sets cookies as the server does: the read sets the antiforgery cookie, the start (which needs it
/// back) sets the visit cookie. It records every request's Cookie and Authorization headers.
final class CookieInstanceProtocol: URLProtocol {
    static let seen = Mutex<[(path: String, cookie: String?, authorization: String?)]>([])

    static func session() -> URLSession {
        let configuration = VisitAPI.plainSession().configuration
        configuration.protocolClasses = [CookieInstanceProtocol.self]
        return URLSession(configuration: configuration)
    }

    override class func canInit(with request: URLRequest) -> Bool {
        true
    }

    override class func canonicalRequest(for request: URLRequest) -> URLRequest {
        request
    }

    override func startLoading() {
        let path = request.url?.path() ?? ""
        let cookie = request.value(forHTTPHeaderField: "Cookie")
        Self.seen.withLock { $0.append((path, cookie, request.value(forHTTPHeaderField: "Authorization"))) }
        let (status, body, setCookie) = Self.answer(path: path, cookie: cookie)
        var headers = ["Content-Type": "application/json"]
        headers["Set-Cookie"] = setCookie
        let response = HTTPURLResponse(url: request.url!, statusCode: status, httpVersion: "HTTP/1.1", headerFields: headers)!
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: Data(body.utf8))
        client?.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {}

    private static func answer(path: String, cookie: String?) -> (Int, String, String?) {
        if path.hasSuffix("/start") {
            guard cookie?.contains(".AspNetCore.Antiforgery=af") == true else {
                return (400, #"{"message":"missing antiforgery"}"#, nil)
            }
            return (200, #"{"state":"GoToWall","wallId":"5c97d764-de30-4729-876a-057113711c6a","wallName":"The Attic","expiresAt":"2026-12-09T10:00:00+00:00"}"#,
                    "bw_visit=grant; path=/; secure; httponly")
        }
        return (200, #"{"state":"Open","wallId":null,"wallName":"The Attic","expiresAt":"2026-12-09T10:00:00+00:00","antiforgery":{"header":"X-Blocwerk-Antiforgery","token":"t"}}"#,
                ".AspNetCore.Antiforgery=af; path=/; secure; httponly")
    }
}

@MainActor
@Suite(.serialized)
struct VisitCookieTests {
    private let origin = URL(string: "https://cookies.blocwerk.test")!
    private let token = "AbCdEfGhIjKlMnOpQrStUvWxYz0123456789-_abcde"

    @Test func theAntiforgeryCookieGoesBackAndTheVisitCookieIsKept() async throws {
        CookieInstanceProtocol.seen.withLock { $0 = [] }
        let api = VisitAPI(origin: origin, session: CookieInstanceProtocol.session())
        let landing = try await api.read(token)
        let answer = try await api.start(token, claim: UUID(), antiforgery: landing.antiforgery)
        #expect(answer.state == .goToWall)
        let start = try #require(CookieInstanceProtocol.seen.withLock { $0.last })
        #expect(start.cookie?.contains(".AspNetCore.Antiforgery=af") == true)
        #expect(api.cookies.contains { $0.name == "bw_visit" && $0.value == "grant" })
        #expect(api.cookies.allSatisfy { $0.domain == "cookies.blocwerk.test" })
    }

    @Test func theLinksOwnInstanceKeyGoesWithTheReadsAndNoKeyMeansGuest() async throws {
        CookieInstanceProtocol.seen.withLock { $0 = [] }
        let link = VisitLink(token: token, origin: origin, instance: origin)
        let other = URL(string: "https://active.blocwerk.test")!
        // The active instance is another one; the link's instance has a key of its own.
        let keys: @Sendable (URL) async -> String? = { $0 == other ? "bwk_active" : ($0 == URL(string: "https://cookies.blocwerk.test")! ? "bwk_b" : nil) }
        let member = VisitAPI.forLink(link, keyFor: keys)
        let probe = VisitAPI(origin: origin, authorizer: member.authorizer, session: CookieInstanceProtocol.session())
        _ = try await probe.read(token)
        #expect(CookieInstanceProtocol.seen.withLock { $0.last?.authorization } == "Bearer bwk_b")
        let guest = VisitAPI(origin: origin, authorizer: VisitAPI.forLink(link) { _ in nil }.authorizer, session: CookieInstanceProtocol.session())
        _ = try await guest.read(token)
        #expect(CookieInstanceProtocol.seen.withLock { $0.last?.authorization } == nil)
    }

    @Test func theJarKeepsNoOtherSitesCookiesAndTheWebViewStaysOnThePort() throws {
        let jar = VisitCookieJar(origin: origin)
        let other = HTTPURLResponse(url: URL(string: "https://evil.example/x")!, statusCode: 200, httpVersion: nil,
                                    headerFields: ["Set-Cookie": "steal=1; path=/"])!
        jar.take(other)
        #expect(jar.cookies.isEmpty)
        let elsewhere = jar.attach(to: URLRequest(url: URL(string: "https://evil.example/x")!))
        #expect(elsewhere.value(forHTTPHeaderField: "Cookie") == nil)
        #expect(!VisitNavigationDelegate.allows(URL(string: "https://cookies.blocwerk.test:8443/walls")!, origin: origin))
        #expect(VisitNavigationDelegate.allows(URL(string: "https://cookies.blocwerk.test/walls")!, origin: origin))
    }
}
