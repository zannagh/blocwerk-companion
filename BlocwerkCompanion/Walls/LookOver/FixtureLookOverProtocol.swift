#if DEBUG
import Foundation

/// Debug screenshots: a look-over with findings for every group action, answered from memory.
final class FixtureLookOverProtocol: URLProtocol {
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
        let state = #"{"pending":true,"openFindings":14,"canLookOver":true,"bouldersMarked":3,"moreBoulders":0,"missingHolds":6}"#
        let json = request.url?.path().hasSuffix("/findings") == true
            ? #"{"state":\#(state),"findings":[\#(Self.findings.joined(separator: ","))]}"#
            : #"{"result":{"settled":2,"asked":2},"state":\#(state)}"#
        let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: Data(json.utf8))
        client?.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {}

    private static func finding(_ kind: Int, _ extra: String = "", boulders: Int = 0) -> String {
        let used = (0..<boulders).map { _ in #"{"id":"\#(UUID().uuidString)"}"# }.joined(separator: ",")
        return #"{"id":"\#(UUID().uuidString)","kind":\#(kind),"status":0,"boulders":[\#(used)]\#(extra)}"#
    }

    private static let newHold = UUID().uuidString

    private static let findings: [String] = [
        finding(6, #","holdKept":true,"looksUnchanged":true"#),
        finding(6, #","holdKept":true,"looksUnchanged":true"#),
        finding(6, #","holdKept":true,"looksUnchanged":true"#),
        finding(7, #","holdKept":true,"covered":true,"otherHoldId":"\#(newHold)""#),
        finding(7, #","holdKept":true,"covered":true,"otherHoldId":"\#(newHold)""#),
        finding(7, #","holdKept":true,"covered":true,"otherHoldId":"\#(newHold)""#),
        finding(1, boulders: 1), finding(1), finding(1), finding(1),
        finding(8, #","confidence":0.95,"overlap":0.0"#), finding(8, #","confidence":0.93,"overlap":0.01"#),
        finding(8, #","confidence":0.6,"overlap":0.8"#), finding(8, #","confidence":0.7,"overlap":0.7"#),
    ]
}
#endif
