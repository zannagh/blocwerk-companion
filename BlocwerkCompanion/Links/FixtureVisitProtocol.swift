#if DEBUG
import Foundation

/// Debug screenshots (`-bwVisitSample YES`): a visitor link to The Attic that is open, then starts.
final class FixtureVisitProtocol: URLProtocol {
    static func session() -> URLSession {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [FixtureVisitProtocol.self]
        return URLSession(configuration: configuration)
    }

    override class func canInit(with request: URLRequest) -> Bool {
        true
    }

    override class func canonicalRequest(for request: URLRequest) -> URLRequest {
        request
    }

    override func startLoading() {
        let ends = ISO8601DateFormatter().string(from: Date.now.addingTimeInterval(20 * 3_600))
        let json = request.url?.path().hasSuffix("/start") == true
            ? #"{"state":"GoToWall","wallId":"5c97d764-de30-4729-876a-057113711c6a","wallName":"The Attic","expiresAt":"\#(ends)"}"#
            : #"{"state":"Open","wallId":null,"wallName":"The Attic","expiresAt":"\#(ends)","antiforgery":{"header":"X-Blocwerk-Antiforgery","token":"t"}}"#
        let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: Data(json.utf8))
        client?.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {}
}
#endif
