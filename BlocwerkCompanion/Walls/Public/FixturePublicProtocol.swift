#if DEBUG
import Foundation

/// UI tests: the public list, the reader's standing and a public wall's documents (from the fixtures), with no network.
final class FixturePublicProtocol: URLProtocol {
    static let origin = URL(string: "https://fixtures.invalid")!

    static func session() -> URLSession {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [FixturePublicProtocol.self]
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
        let isDocument = path.hasPrefix("/api/walls/")
        let data = isDocument ? Self.fixture(path) : Data(json(for: path).utf8)
        let response = HTTPURLResponse(
            url: request.url!, statusCode: data == nil ? 404 : 200, httpVersion: nil, headerFields: nil)!
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: data ?? Data())
        client?.urlProtocolDidFinishLoading(self)
    }

    /// The listed walls have no documents of their own: they read those of the sample wall.
    private static func fixture(_ path: String) -> Data? {
        let sample = path.replacing(/6b1b0c2e-1111-4a6f-9c11-00000000c00[12]/, with: WallPaths.id(DebugLaunch.sampleWallId))
        return FixtureWallDataSource.fileName(for: sample)
            .flatMap { DebugLaunch.fixtureBundle.url(forResource: $0, withExtension: nil) }
            .flatMap { try? Data(contentsOf: $0) }
    }

    private func json(for path: String) -> String {
        let walls = #"{"id":"6b1b0c2e-1111-4a6f-9c11-00000000c001","name":"Cellar Board"},"#
            + #"{"id":"6b1b0c2e-1111-4a6f-9c11-00000000c002","name":"Barn Wall"}"#
        let list = request.url?.query() == nil
            ? #"{"walls":[\#(walls)],"nextPage":1}"# : #"{"walls":[],"nextPage":null}"#
        let phase = DebugLaunch.tabSamples?.contains("joined") == true ? "alreadyMember" : "canRequest"
        return path == PublicWallsAPI.path ? list : #"{"phase":"\#(phase)"}"#
    }

    override func stopLoading() {}
}
#endif
