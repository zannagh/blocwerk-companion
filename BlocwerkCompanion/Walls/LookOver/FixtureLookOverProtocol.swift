#if DEBUG
import Foundation
import Synchronization

/// Debug screenshots: a look-over answered from memory, so that each read says what the writes before it did.
final class FixtureLookOverProtocol: URLProtocol {
    private static let wall = Mutex(FixtureLookOverWall())

    static func client() -> APIClient {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [FixtureLookOverProtocol.self]
        return APIClient(baseURL: URL(string: "https://fixtures.invalid")!, session: URLSession(configuration: configuration))
    }

    override class func canInit(with request: URLRequest) -> Bool {
        true
    }

    override class func canonicalRequest(for request: URLRequest) -> URLRequest {
        request
    }

    override func startLoading() {
        let data = answer()
        let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: data)
        client?.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {}

    private func answer() -> Data {
        let parts = request.url?.path().split(separator: "/").map(String.init) ?? []
        let route = Array(parts.drop { $0 != "look-over" }.dropFirst())
        if request.httpMethod != "POST", route.count == 3 {
            let colour = Self.wall.withLock { $0.colour(of: route[1]) }
            return FixtureLookOverPicture.png(colour: colour, isOld: route[2] == "old")
        }
        if request.httpMethod != "POST", route == ["panel-size"] {
            return Self.data(["width": FixtureLookOverPhoto.size.width, "height": FixtureLookOverPhoto.size.height])
        }
        if request.httpMethod != "POST", route == ["holds"] {
            return Self.data(Self.wall.withLock { $0.panelHolds })
        }
        let sent = body()
        return Self.wall.withLock { wall in
            let document = request.httpMethod == "POST" ? wall.write(route, body: sent) : wall.document
            return Self.data(document)
        }
    }

    private static func data(_ document: Any) -> Data {
        (try? JSONSerialization.data(withJSONObject: document)) ?? Data()
    }

    /// The session hands a body on as a stream.
    private func body() -> [String: Any] {
        guard let stream = request.httpBodyStream else {
            return [:]
        }
        stream.open()
        defer { stream.close() }
        var data = Data()
        var buffer = [UInt8](repeating: 0, count: 4096)
        while stream.hasBytesAvailable {
            let count = stream.read(&buffer, maxLength: buffer.count)
            guard count > 0 else {
                break
            }
            data.append(buffer, count: count)
        }
        return (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] ?? [:]
    }
}
#endif
