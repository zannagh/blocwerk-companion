#if DEBUG
import Foundation

/// Debug screenshots: a wall update waiting for its review, answered from memory.
final class FixtureUpdateReviewProtocol: URLProtocol {
    static func client() -> APIClient {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [FixtureUpdateReviewProtocol.self]
        return APIClient(baseURL: URL(string: "https://fixtures.invalid")!, session: URLSession(configuration: configuration))
    }

    override class func canInit(with request: URLRequest) -> Bool {
        true
    }

    override class func canonicalRequest(for request: URLRequest) -> URLRequest {
        request
    }

    override func startLoading() {
        let (status, json) = Self.answer(path: request.url?.path() ?? "", method: request.httpMethod ?? "GET")
        let response = HTTPURLResponse(url: request.url!, statusCode: status, httpVersion: nil, headerFields: nil)!
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: Data(json.utf8))
        client?.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {}

    private static let run = #"{"id":"0b7a3c1e-2d4f-4a6b-8c9d-0e1f2a3b4c5d","status":4,"summaryUpdating":false,"check3DPending":false}"#

    private static let failedRun = #"{"id":"0b7a3c1e-2d4f-4a6b-8c9d-0e1f2a3b4c5d","status":7,"error":"\#(DebugLaunch.updateFailure)"}"#

    static func answer(path: String, method: String) -> (Int, String) {
        if path.hasSuffix("/review") {
            return (200, UpdateReviewFixture.json)
        }
        if path.hasSuffix("/review/answers") || path.hasSuffix("/review/accept") {
            return (202, #"{"answered":1,"complete":true}"#)
        }
        if path.hasSuffix("/summary") {
            return (200, UpdateReviewFixture.summaryJSON)
        }
        if path.hasSuffix("/apply") {
            return (202, #"{"refreshId":"0b7a3c1e-2d4f-4a6b-8c9d-0e1f2a3b4c5d","decisionsVersion":"v-41"}"#)
        }
        if DebugLaunch.updateFails {
            let isAway = method == "DELETE" || DebugLaunch.isFailedUpdateAway
            DebugLaunch.isFailedUpdateAway = isAway
            return isAway ? (method == "DELETE" ? 204 : 404, "") : (200, failedRun)
        }
        if path.hasSuffix("/refresh") || path.hasSuffix(WallPaths.id(UpdateReviewFixture.runId)) {
            return (200, run)
        }
        return (404, "")
    }
}
#endif
