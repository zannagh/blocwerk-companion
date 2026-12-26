import Foundation
import Synchronization

/// Holds every request until the test releases it, then answers 200 with the session's body: an instance that answers
/// late. One host per session, so tests running side by side never release each other's requests.
/// The held requests sit behind a lock (not a `Mutex`, which will not take a request still owned by the loading system).
final class HeldURLProtocol: URLProtocol {
    private static let lock = NSLock()
    nonisolated(unsafe) private static var held: [String: [HeldURLProtocol]] = [:]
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
        lock.withLock { held[base.host() ?? ""]?.count ?? 0 }
    }

    /// Answers every request to `base` that is waiting.
    static func release(_ base: URL) {
        let host = base.host() ?? ""
        let waiting = lock.withLock { held.removeValue(forKey: host) ?? [] }
        let body = bodies.withLock { $0[host] ?? Data() }
        for request in waiting {
            request.answer(body)
        }
    }

    /// Answers the waiting requests to `base` with this query, with a body of their own; the others wait on.
    static func release(_ base: URL, query: String, answering body: Data) {
        let host = base.host() ?? ""
        let chosen = lock.withLock {
            let all = held[host] ?? []
            held[host] = all.filter { $0.request.url?.query() != query }
            return all.filter { $0.request.url?.query() == query }
        }
        for request in chosen {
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
        Self.lock.withLock { Self.held[host, default: []].append(self) }
    }

    override func stopLoading() {}

    private func answer(_ body: Data) {
        let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: body)
        client?.urlProtocolDidFinishLoading(self)
    }
}
