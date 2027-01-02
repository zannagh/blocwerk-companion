import Foundation
import Synchronization

/// Answers 200 and then feeds the body in pieces for as long as it is listened to. The first part of the host says how:
/// `endless` big pieces with nothing announced, `slow` one byte at a time, `huge` an announced length and one byte,
/// `cached` a short body any URL cache may keep.
final class TrickleURLProtocol: URLProtocol, @unchecked Sendable {
    private let stopped = Mutex(false)

    static func session(_ how: String, cache: URLCache? = nil) -> (URLSession, URL) {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [TrickleURLProtocol.self]
        configuration.urlCache = cache
        let base = URL(string: "https://\(how).\(UUID().uuidString.lowercased()).test")!
        return (URLSession(configuration: configuration), base)
    }

    override class func canInit(with request: URLRequest) -> Bool {
        true
    }

    override class func canonicalRequest(for request: URLRequest) -> URLRequest {
        request
    }

    override func startLoading() {
        let how = request.url?.host()?.split(separator: ".").first.map(String.init) ?? ""
        let headers = how == "huge" ? ["Content-Length": "6000000", "Content-Type": "model/gltf-binary"] : ["Cache-Control": "max-age=600"]
        let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: "HTTP/1.1", headerFields: headers)!
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: how == "cached" ? .allowed : .notAllowed)
        if how == "cached" {
            client?.urlProtocol(self, didLoad: Data("shape".utf8))
            client?.urlProtocolDidFinishLoading(self)
        } else if how == "huge" {
            // The answer is only handed on once some of the body has come.
            client?.urlProtocol(self, didLoad: Data(count: 1))
        } else {
            feed(bytes: how == "slow" ? 1 : 256 * 1024)
        }
    }

    override func stopLoading() {
        stopped.withLock { $0 = true }
    }

    private func feed(bytes: Int) {
        DispatchQueue.global().asyncAfter(deadline: .now() + .milliseconds(20)) { [self] in
            guard !stopped.withLock({ $0 }) else {
                return
            }
            client?.urlProtocol(self, didLoad: Data(count: bytes))
            feed(bytes: bytes)
        }
    }
}
