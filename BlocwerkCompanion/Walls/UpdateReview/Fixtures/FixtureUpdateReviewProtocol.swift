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

    /// `-bwUpdateLater YES`: no update for the first five seconds.
    private static let comesLater = UserDefaults.standard.bool(forKey: "bwUpdateLater")
    private static let firstAsked = Date.now

    /// Applied, with boulders of the sample wall in the archive.
    private static let doneRun = #"{"id":"0b7a3c1e-2d4f-4a6b-8c9d-0e1f2a3b4c5d","status":6,"summary":{"bouldersToArchive":[\#(archived)]}}"#
    private static let archived = [
        ("7ec12dff-470d-4173-a9fd-e5addb1db58c", "Crimp City"), ("745cf9e7-78cd-40b7-bc70-6ce9f2e76e8e", "The long way round the corner"),
        ("7ec12dff-470d-4173-a9fd-e5addb1db58d", "Sunrise"), ("7ec12dff-470d-4173-a9fd-e5addb1db58e", "Warm-up"),
    ].map { #"{"id":"\#($0.0)","name":"\#($0.1)"}"# }.joined(separator: ",")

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
        if path.hasSuffix("/refresh"), comesLater, Date.now.timeIntervalSince(firstAsked) < 5 {
            return (404, "")
        }
        if DebugLaunch.updateFails {
            let isAway = method == "DELETE" || DebugLaunch.isFailedUpdateAway
            DebugLaunch.isFailedUpdateAway = isAway
            return isAway ? (method == "DELETE" ? 204 : 404, "") : (200, failedRun)
        }
        if path.hasSuffix("/refresh") || path.hasSuffix(WallPaths.id(UpdateReviewFixture.runId)) {
            return (200, DebugLaunch.updateIsDone ? doneRun : run)
        }
        return (404, "")
    }
}
#endif
