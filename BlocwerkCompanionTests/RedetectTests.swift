import Foundation
import Synchronization
import Testing
@testable import Blocwerk

@MainActor
struct RedetectTests {
    private let wall = UUID(uuidString: "5C97D764-DE30-4729-876A-057113711C6A")!
    private let panel = UUID(uuidString: "7A000000-0000-4000-8000-0000000000A1")!
    nonisolated private static let plan = "7a000000-0000-4000-8000-0000000000d1"
    nonisolated private static let ready = #"""
    {"planId":"7a000000-0000-4000-8000-0000000000d1","state":"Ready","expiresAt":"2026-12-08T10:00:00+00:00","message":null,
    "plan":{"summary":{"detected":3,"betterShapes":1,"filledOutlines":0,"newHolds":1,"merges":[],"forReview":0,"removed":0,"handShapesKept":0,"skipped":0},
    "proposals":[
    {"key":"shape:1","kind":"BetterShape","holdId":"7a000000-0000-4000-8000-000000000001","otherHoldIds":[],"detections":[0],"safe":true,"score":0.9,"doubt":"None","earlier":null},
    {"key":"shape:2","kind":"BetterShape","holdId":"7a000000-0000-4000-8000-000000000002","otherHoldIds":[],"detections":[1],"safe":true,"score":0.8,"doubt":"None","earlier":null},
    {"key":"new:2","kind":"NewHold","holdId":null,"otherHoldIds":[],"detections":[2],"safe":false,"score":0.7,"doubt":"PaleHold","earlier":{"kind":0,"when":"2026-11-20T10:00:00+00:00"}}],
    "detections":[{"index":0,"x":0.2,"y":0.3,"radius":0.03,"shapePoints":[{"dx":-0.01,"dy":0},{"dx":0.01,"dy":0},{"dx":0,"dy":0.01}],"color":"red"},
    {"index":1,"x":0.5,"y":0.5,"radius":0.02,"shapePoints":null,"color":null},{"index":2,"x":0.7,"y":0.5,"radius":0.02,"shapePoints":null,"color":null}],"photoAspect":1.33,"turnedDown":0,"untraced":0}}
    """#

    @Test func aPlanIsPolledUntilReadyThenTheAcceptedKeysAreApplied() async throws {
        let calls = Mutex(0)
        let (session, base) = StubURLProtocol.session { request in
            let call = calls.withLock { $0 += 1; return $0 }
            if request.url?.path().hasSuffix("/apply") == true {
                return (200, Data(#"{"detected":3,"betterShapes":2,"filledOutlines":0,"newHolds":0,"merges":[],"forReview":0,"removed":0,"handShapesKept":0,"skipped":0,"stale":["new:2"]}"#.utf8))
            }
            return call == 1
                ? (202, Data(#"{"planId":"\#(Self.plan)","state":"Running","expiresAt":"2026-12-08T10:00:00+00:00","plan":null,"message":null}"#.utf8))
                : (200, Data(Self.ready.utf8))
        }
        let model = RedetectModel(wallId: wall, panelId: panel, client: APIClient(baseURL: base, session: session), pollEvery: .milliseconds(1))
        await model.start()
        let plan = try #require(model.plan)
        #expect(plan.proposals.count == 3)
        #expect(RedetectText.bulkLabel(model.openSafe.count) == "Accept the 2 safe shape updates")
        model.acceptSafe()
        model.answers["new:2"] = false
        #expect(model.accepted == ["shape:1", "shape:2"])
        #expect(await model.apply())
        let apply = try #require(StubURLProtocol.recorded(for: base).last)
        #expect(apply.url?.path() == "/api/v1/walls/5c97d764-de30-4729-876a-057113711c6a/panels/7a000000-0000-4000-8000-0000000000a1/redetect/\(Self.plan)/apply")
        let body = try #require(try JSONSerialization.jsonObject(with: apply.httpBody ?? Data()) as? [String: [String]])
        #expect(body == ["accepted": ["shape:1", "shape:2"]])
        #expect(model.done == "Applied: 2 better shapes. 1 proposal left out: the hold changed since.")
    }

    @Test(arguments: [
        (200, #"{"available":true}"#, true),
        (200, #"{"available":false}"#, false),
        // An older instance has no such route; the others say nothing about the switch either.
        (404, "", nil), (405, "", nil), (404, #"{"message":"That panel is not one of this wall's."}"#, nil), (500, "", nil), (200, "{}", nil),
    ] as [(Int, String, Bool?)])
    func onlyAnInstanceThatSaysSoOffersReDetect(status: Int, body: String, offered: Bool?) async throws {
        let (session, base) = StubURLProtocol.session { _ in (status, Data(body.utf8)) }
        #expect(await APIClient(baseURL: base, session: session).offersRedetect(wall, panelId: panel) == offered)
        let asked = try #require(StubURLProtocol.recorded(for: base).last)
        #expect(asked.httpMethod == "GET")
        #expect(asked.url?.path() == "/api/v1/walls/5c97d764-de30-4729-876a-057113711c6a/panels/7a000000-0000-4000-8000-0000000000a1/redetect")
    }

    @Test func aBusyServerSaysSo() async {
        let busy = "The server is running as many re-detects as it can. Try again in a minute."
        let (session, base) = StubURLProtocol.session { _ in (429, Data(#"{"message":"\#(busy)"}"#.utf8)) }
        let model = RedetectModel(wallId: wall, panelId: panel, client: APIClient(baseURL: base, session: session))
        await model.start()
        #expect(model.failure == busy)
    }

    @Test func theCardsUseTheWebsWords() throws {
        let state = try DocumentDecoder.decode(RedetectState.self, from: Data(Self.ready.utf8))
        let newHold = try #require(state.plan?.proposals.last)
        #expect(RedetectText.heading(newHold) == "A hold that is not on the wall yet")
        #expect(RedetectText.acceptLabel(newHold) == "Add the hold")
        #expect(RedetectText.keepLabel(for: newHold) == "Do not add")
        #expect(RedetectText.why(newHold.doubt) == "The hold hardly stands out from the wall.")
        #expect(RedetectText.earlier(newHold.earlier)?.hasPrefix("You answered \"Not a hold\" here on ") == true)
    }

    private func readyModel(apply: (Int, String)) -> (RedetectModel, URL) {
        let (session, base) = StubURLProtocol.session { request in
            request.url?.path().hasSuffix("/apply") == true ? (apply.0, Data(apply.1.utf8)) : (200, Data(Self.ready.utf8))
        }
        let model = RedetectModel(wallId: wall, panelId: panel, client: APIClient(baseURL: base, session: session), pollEvery: .milliseconds(1))
        return (model, base)
    }

    /// The stored holds are read for the pictures; without them the review stays and its cards say so in words.
    @Test(arguments: [200, 500]) func theHoldsAreReadForThePictures(status: Int) async throws {
        let holds = #"[{"id":"7a000000-0000-4000-8000-000000000001","x":0.2,"y":0.3,"radius":0.02,"shapePoints":null,"color":null,"hasProposedColor":false,"category":"Hand","material":null,"handType":null,"isOnKickboard":false,"needsReview":false,"isVirtual":false}]"#
        let (session, base) = StubURLProtocol.session { request in
            request.url?.path().hasSuffix("/holds") == true ? (status, Data(holds.utf8)) : (200, Data(Self.ready.utf8))
        }
        let model = RedetectModel(wallId: wall, panelId: panel, client: APIClient(baseURL: base, session: session), pollEvery: .milliseconds(1))
        await model.start()
        let plan = try #require(model.plan)
        #expect(model.failure == nil)
        #expect((model.pictures(of: plan.proposals[0]) != nil) == (status == 200))
        // Its stored hold is not among those read.
        #expect(model.pictures(of: plan.proposals[1]) == nil)
        // A new hold on bare wall needs no stored one.
        #expect(model.pictures(of: plan.proposals[2]) != nil)
    }

    @Test func anApplyRefusedMeanwhileKeepsTheReviewAndItsAnswers() async throws {
        let (model, _) = readyModel(apply: (409, #"{"message":"Another apply is running on this panel."}"#))
        await model.start()
        model.acceptSafe()
        #expect(!(await model.apply()))
        #expect(model.applyFailure == "Another apply is running on this panel.")
        #expect(model.plan != nil)
        #expect(model.accepted == ["shape:1", "shape:2"])
        #expect(model.failure == nil)
    }

    @Test func aGonePanelSaysSoAndABare404IsExplained() async throws {
        let (model, _) = readyModel(apply: (404, #"{"message":"That panel is not one of this wall's."}"#))
        await model.start()
        await model.apply()
        #expect(model.applyFailure == "That panel is not one of this wall's.")
        #expect(RedetectModel.message(for: APIError.status(404)).hasPrefix("This panel cannot be re-detected from the app"))
    }

    @Test func pollingStopsAfterItsLimit() async {
        let (session, base) = StubURLProtocol.session { _ in
            (202, Data(#"{"planId":"\#(Self.plan)","state":"Running","expiresAt":"2026-12-08T10:00:00+00:00","plan":null,"message":null}"#.utf8))
        }
        let model = RedetectModel(wallId: wall, panelId: panel, client: APIClient(baseURL: base, session: session),
                                  pollEvery: .milliseconds(1), pollCap: .milliseconds(4), pollLimit: .milliseconds(20))
        await model.start()
        #expect(model.failure == "Re-detect is taking longer than usual. Close this and try again in a while.")
        let polls = StubURLProtocol.recorded(for: base).filter { $0.httpMethod == "GET" }.count
        #expect(polls > 1 && polls < 12)
        #expect(StubURLProtocol.recorded(for: base).last?.httpMethod == "DELETE")
    }

    @Test func retryAfterIsKeptBetweenOneAndThirtySeconds() async throws {
        let wall = wall
        let panel = panel
        let (session, base) = RetryAfterProtocol.session()
        let client = APIClient(baseURL: base, session: session)
        RetryAfterProtocol.value = "0"
        #expect(try await client.redetect(wall, panelId: panel, planId: UUID()).1 == .seconds(1))
        RetryAfterProtocol.value = "600"
        #expect(try await client.redetect(wall, panelId: panel, planId: UUID()).1 == .seconds(30))
    }
}

/// Answers a running plan with the Retry-After it is told.
final class RetryAfterProtocol: URLProtocol {
    nonisolated(unsafe) static var value = "1"

    static func session() -> (URLSession, URL) {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [RetryAfterProtocol.self]
        return (URLSession(configuration: configuration), URL(string: "https://retry.blocwerk.test")!)
    }

    override class func canInit(with request: URLRequest) -> Bool {
        true
    }

    override class func canonicalRequest(for request: URLRequest) -> URLRequest {
        request
    }

    override func startLoading() {
        let body = #"{"planId":"7a000000-0000-4000-8000-0000000000d1","state":"Running","expiresAt":"2026-12-08T10:00:00+00:00","plan":null,"message":null}"#
        let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: "HTTP/1.1", headerFields: ["Retry-After": Self.value])!
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: Data(body.utf8))
        client?.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {}
}
