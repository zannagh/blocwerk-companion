import Foundation
import Testing
@testable import Blocwerk

/// The training photo's merge and split routes: offered by the instance's version, with the stamp in what changes.
struct TrainingHoldRoutesTests {
    private let id = UUID(uuidString: "7F000000-0000-4000-8000-000000000001")!
    private let first = UUID(uuidString: "7F000000-0000-4000-8000-0000000000A1")!
    private let second = UUID(uuidString: "7F000000-0000-4000-8000-0000000000A2")!

    private func service(version: String) -> (HTTPWallTrainingService, URL) {
        let answer = #"""
            {"batchId":"7f000000-0000-4000-8000-0000000000b1","keptHoldId":"7f000000-0000-4000-8000-0000000000a1",
            "otherHoldId":"7f000000-0000-4000-8000-0000000000a2","movedBoulders":0,"flaggedForReview":0,"stamp":4,
            "reverted":true,"error":null}
            """#
        let (session, base) = StubURLProtocol.session { request in
            if request.url?.path().hasSuffix("/api/v1/info") == true {
                return (200, Data(#"{"contractVersion":"\#(version)","oldestContractVersion":"1.0.0"}"#.utf8))
            }
            return (200, Data(answer.utf8))
        }
        return (HTTPWallTrainingService(client: APIClient(baseURL: base, session: session)), base)
    }

    private func body(_ request: URLRequest) throws -> [String: Any] {
        let data = try #require(request.httpBody)
        return try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
    }

    @Test func anOlderInstanceIsOfferedNothing() async {
        let (older, _) = service(version: "1.2.0")
        #expect(await older.holdRoutes(id) == nil)
        let (newer, _) = service(version: "1.3.0")
        #expect(await newer.holdRoutes(id) != nil)
    }

    @Test func mergeAndSplitSayTheStampAndTheirPreviewsDoNot() async throws {
        let (service, base) = service(version: "1.3.0")
        let routes = try #require(await service.holdRoutes(id))
        let merged = try await routes.merge(first, second, 3)
        _ = try await routes.split(first, [NormalizedPoint(x: 0.1, y: 0.2), NormalizedPoint(x: 0.3, y: 0.4)], 4)
        _ = try? await routes.previewSplit(first, [NormalizedPoint(x: 0.1, y: 0.2)])
        let undone = try await routes.undo(merged.result.batchId)
        #expect(merged.stamp == 4 && merged.result.keptHoldId == first && undone.stamp == 4 && undone.reverted)

        let sent = Array(StubURLProtocol.recorded(for: base).dropFirst())
        let project = "/api/v1/me/wall-training/projects/7f000000-0000-4000-8000-000000000001/holds"
        #expect(sent.map { $0.url?.path() ?? "" } == [
            "\(project)/merge",
            "\(project)/7f000000-0000-4000-8000-0000000000a1/split",
            "\(project)/7f000000-0000-4000-8000-0000000000a1/split/preview",
            "\(project)/tools/7f000000-0000-4000-8000-0000000000b1/undo",
        ])
        #expect(sent.allSatisfy { $0.httpMethod == "POST" })
        let merge = try body(sent[0])
        #expect(merge["firstId"] as? String == "7f000000-0000-4000-8000-0000000000a1" && merge["stamp"] as? Int == 3)
        #expect(merge["secondId"] as? String == "7f000000-0000-4000-8000-0000000000a2")
        #expect(try body(sent[1])["stamp"] as? Int == 4 && (try body(sent[1])["stroke"] as? [Any])?.count == 2)
        #expect(try body(sent[2])["stamp"] == nil)
    }
}
