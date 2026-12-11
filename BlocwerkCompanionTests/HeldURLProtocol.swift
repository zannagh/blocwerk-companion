import Foundation
import Synchronization

/// Holds every request until the test releases it, then answers 200 with the session's body: an instance that answers
/// late. One host per session, so tests running side by side never release each other's requests.
/// Unchecked: the held requests are only touched behind the mutex, and answered once.
final class HeldURLProtocol: URLProtocol, @unchecked Sendable {
    private static let held = Mutex<[String: [HeldURLProtocol]]>([:])
    private static let bodies = Mutex<[String: Data]>([:])

    static func session(answering body: Data) -> (URLSession, URL) {
        let host = "\(UUID().uuidString.lowercased()).held"
        bodies.withLock { $0[host] = body }
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [HeldURLProtocol.self]
        return (URLSession(configuration: configuration), URL(string: "https://\(host)")!)
    }

    /// How many requests to `base` are waiting.
    static func waiting(at base: URL) -> Int {
        held.withLock { $0[base.host() ?? ""]?.count ?? 0 }
    }

    /// Answers every request to `base` that is waiting.
    static func release(_ base: URL) {
        let host = base.host() ?? ""
        let waiting = held.withLock { $0.removeValue(forKey: host) ?? [] }
        let body = bodies.withLock { $0[host] ?? Data() }
        for request in waiting {
            request.answer(body)
        }
    }

    override class func canInit(with request: URLRequest) -> Bool {
        true
    }

    override class func canonicalRequest(for request: URLRequest) -> URLRequest {
        request
    }

    override func startLoading() {
        let host = request.url?.host() ?? ""
        // Handed to the mutex: the loading system keeps no other use of it until it is answered.
        nonisolated(unsafe) let waiting = self
        Self.held.withLock { $0[host, default: []].append(waiting) }
    }

    override func stopLoading() {}

    private func answer(_ body: Data) {
        let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: body)
        client?.urlProtocolDidFinishLoading(self)
    }
}
