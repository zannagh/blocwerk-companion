import Foundation
import Testing
@testable import Blocwerk

@MainActor
struct LookOverGroupsTests {
    private let wall = UUID(uuidString: "5C97D764-DE30-4729-876A-057113711C6A")!

    @Test func decodesTheFindingsWithNumberKinds() throws {
        let json = #"""
        {"state":{"pending":true,"openFindings":2,"canLookOver":true,"bouldersMarked":1,"moreBoulders":0,"missingHolds":1},
        "findings":[{"id":"6b1b0c2e-3333-4a6f-9c11-000000000001","kind":5,"status":0,"answer":null,"generation":7,
        "oldHoldId":null,"holdId":null,"otherHoldId":"6b1b0c2e-3333-4a6f-9c11-000000000009","holdName":"yellow",
        "boulders":[{"id":"6b1b0c2e-3333-4a6f-9c11-000000000002","name":"Sloper","needsReview":true}],"answers":[0,3],
        "holdKept":true,"keptAtUpdate":true,"covered":true,"closedReason":null},
        {"id":"6b1b0c2e-3333-4a6f-9c11-000000000003","kind":42,"status":1,"boulders":[]}]}
        """#
        let decoded = try DocumentDecoder.decode(LookOverFindings.self, from: Data(json.utf8))
        #expect(decoded.findings[0].kind == .replacedByOther)
        #expect(decoded.findings[0].isMissing)
        #expect(decoded.findings[0].boulders.count == 1)
        #expect(decoded.findings[1].kind == .other)
        #expect(!decoded.findings[1].isOpen)
    }

    @Test func eachGroupCountsWhatTheWebCounts() {
        let other = UUID()
        let findings = [
            LookOverFinding(kind: .notFound, holdKept: true, looksUnchanged: true),
            LookOverFinding(kind: .notFound, holdKept: true, looksUnchanged: true),
            LookOverFinding(kind: .notFound, boulders: [LookOverFindingBoulder(id: UUID())], holdKept: true, looksUnchanged: true),
            LookOverFinding(kind: .sameSpot, otherHoldId: other, holdKept: true, covered: true),
            LookOverFinding(kind: .sameSpot, otherHoldId: other, holdKept: true, covered: true),
            LookOverFinding(kind: .sameSpot, otherHoldId: other, holdKept: true),
            LookOverFinding(kind: .unsureMatch, boulders: [LookOverFindingBoulder(id: UUID())]),
            LookOverFinding(kind: .unsureMatch), LookOverFinding(kind: .unsureMatch),
            LookOverFinding(kind: .unsureMatch, status: 1),
            LookOverFinding(kind: .discardedDetection, confidence: 0.95),
            LookOverFinding(kind: .discardedDetection, confidence: 0.91, overlap: 0.01),
            LookOverFinding(kind: .discardedDetection, confidence: 0.99, overlap: 0.6),
        ]
        let labels = LookOverGroups.actions(findings).map(\.label)
        #expect(labels == [
            "Not there any more: the 2 holds under a new hold that no boulder uses",
            "Keep all 2",
            "Keep the 3 old holds",
            "Remove the 3 old holds",
            "Mark the 2 unsure matches that no boulder uses as same hold",
            "Mark all 3 unsure matches as same hold",
            "Add all 2 with confidence ≥ 0.9 that overlap no hold",
        ])
        let keep = LookOverGroups.actions(findings)[2]
        #expect(keep.kind == .settle)
        #expect(keep.request.kind == "SameSpot")
        #expect(keep.request.onlyWithoutBoulders)
    }

    @Test func aGroupOfOneIsAskedAlone() {
        let findings = [LookOverFinding(kind: .notFound, holdKept: true, looksUnchanged: true), LookOverFinding(kind: .unsureMatch)]
        #expect(LookOverGroups.actions(findings).isEmpty)
    }

    @Test func theActionsPostToTheirRoutesWithTheShownIds() async throws {
        let (session, base) = StubURLProtocol.session { request in
            request.url?.path().hasSuffix("/panel-size") == true
                ? (200, Data(#"{"width":4032,"height":3024}"#.utf8))
                : (200, Data(#"{"result":{"settled":1,"asked":2},"state":{"pending":true,"openFindings":1,"canLookOver":true,"bouldersMarked":0,"moreBoulders":0,"missingHolds":0}}"#.utf8))
        }
        let client = APIClient(baseURL: base, session: session)
        let id = UUID(uuidString: "6B1B0C2E-3333-4A6F-9C11-000000000001")!
        let request = LookOverBulkRequest(findingIds: [id], kind: "UnsureMatch", onlyWithoutBoulders: true)
        let answer = try await client.lookOverBulk(wall, .settle, request)
        #expect(answer.result == LookOverBulkResult(settled: 1, asked: 2))
        let sent = try #require(StubURLProtocol.recorded(for: base).first)
        #expect(sent.url?.path() == "/api/walls/5c97d764-de30-4729-876a-057113711c6a/look-over/settle")
        let body = try #require(try JSONSerialization.jsonObject(with: sent.httpBody ?? Data()) as? [String: Any])
        #expect(body["findingIds"] as? [String] == ["6b1b0c2e-3333-4a6f-9c11-000000000001"])
        #expect(body["kind"] as? String == "UnsureMatch")
        #expect(body["onlyWithoutBoulders"] as? Bool == true)
    }

    @Test func theSentencesAfterAnAction() {
        let remove = LookOverGroupAction(section: "", label: "", question: "", kind: .removeUnused, request: LookOverBulkRequest(findingIds: []))
        #expect(LookOverCopy.done(remove, LookOverBulkResult(settled: 3, asked: 3)) == "3 holds removed.")
        #expect(LookOverCopy.done(remove, LookOverBulkResult(settled: 1, asked: 3))
            == "1 of 3 holds removed; the others were answered meanwhile, or a boulder uses them by now.")
    }

    @Test func theMissingHoldsAreAskedInTheWebsOrder() {
        let panel = UUID()
        let low = LookOverFinding(kind: .notFound, holdKept: true, spotX: 0.9, spotY: 0.9, panelId: panel)
        let topRight = LookOverFinding(kind: .notFound, holdKept: true, spotX: 0.8, spotY: 0.05, panelId: panel)
        let topLeft = LookOverFinding(kind: .notFound, holdKept: true, spotX: 0.1, spotY: 0.06, panelId: panel)
        let covered = LookOverFinding(kind: .sameSpot, holdKept: true, covered: true, panelId: panel)
        let used = LookOverFinding(kind: .notFound, boulders: [LookOverFindingBoulder(id: UUID())], holdKept: true, panelId: panel)
        let order = LookOverGroups.missingOrder([low, topRight, covered, topLeft, used]).map(\.id)
        #expect(order == [used.id, covered.id, topLeft.id, topRight.id, low.id])
    }
}
