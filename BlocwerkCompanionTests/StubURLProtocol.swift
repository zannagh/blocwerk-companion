import Foundation
import Synchronization

/// Answers requests from canned handlers, one per host, so tests running side by side don't see
/// each other's answers. Every request is recorded.
final class StubURLProtocol: URLProtocol {
    typealias Handler = @Sendable (URLRequest) -> (Int, Data)

    /// As a status: the request never gets an answer.
    static let noAnswer = 0
    /// As a status: the instance cannot be reached.
    static let offline = -1
    /// As a status: the wait for an answer is over, at once. What a test of a lost answer uses, so that it does not
    /// wait the session's real minute.
    static let timedOut = -2

    private static let handlers = Mutex<[String: Handler]>([:])
    private static let requests = Mutex<[String: [URLRequest]]>([:])
    private static let headers = Mutex<[String: [String: String]]>([:])

    /// A session whose requests to a fresh host are answered by `handler`, each with `headers`; returns the base URL.
    static func session(headers: [String: String] = [:], _ handler: @escaping Handler) -> (URLSession, URL) {
        let host = "\(UUID().uuidString.lowercased()).test"
        handlers.withLock { $0[host] = handler }
        Self.headers.withLock { $0[host] = headers }
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [StubURLProtocol.self]
        return (URLSession(configuration: configuration), URL(string: "https://\(host)")!)
    }

    static func recorded(for base: URL) -> [URLRequest] {
        requests.withLock { $0[base.host() ?? ""] ?? [] }
    }

    override class func canInit(with request: URLRequest) -> Bool {
        true
    }

    override class func canonicalRequest(for request: URLRequest) -> URLRequest {
        request
    }

    override func startLoading() {
        let host = request.url?.host() ?? ""
        var recorded = request
        if let stream = request.httpBodyStream {
            recorded.httpBody = Self.read(stream)
        }
        Self.requests.withLock { $0[host, default: []].append(recorded) }
        let handler = Self.handlers.withLock { $0[host] }
        let (status, data) = handler?(recorded) ?? (404, Data())
        guard status != Self.noAnswer else {
            return
        }
        guard status != Self.offline else {
            client?.urlProtocol(self, didFailWithError: URLError(.notConnectedToInternet))
            return
        }
        guard status != Self.timedOut else {
            client?.urlProtocol(self, didFailWithError: URLError(.timedOut))
            return
        }
        let fields = Self.headers.withLock { $0[host] }
        let response = HTTPURLResponse(url: request.url!, statusCode: status, httpVersion: nil, headerFields: fields)!
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: data)
        client?.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {}

    private static func read(_ stream: InputStream) -> Data {
        stream.open()
        defer { stream.close() }
        var data = Data()
        var buffer = [UInt8](repeating: 0, count: 4096)
        while stream.hasBytesAvailable {
            let count = stream.read(&buffer, maxLength: buffer.count)
            if count <= 0 {
                break
            }
            data.append(buffer, count: count)
        }
        return data
    }
}
