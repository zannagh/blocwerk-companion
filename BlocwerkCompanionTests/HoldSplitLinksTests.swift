import Foundation
import Testing
@testable import Blocwerk

/// A cut asks which part keeps the links to the neighbouring photo.
@MainActor
struct HoldSplitLinksTests {
    private let wall = UUID()
    private let hold = UUID()
    private let boulders = (1...3).map { UUID(uuidString: "7A000000-0000-4000-8000-0000000000B\($0)")! }

    private func tools(links: Int) -> (HoldToolsModel, URL) {
        let list = boulders.map { #"{"id":"\#($0.uuidString)","name":"B","isHistoric":false}"# }.joined(separator: ",")
        let preview = #"{"refusal":null,"larger":null,"smaller":null,"boulders":[\#(list)],"panelLinks":\#(links)}"#
        let result = #"{"batchId":"\#(UUID())","keptHoldId":"\#(UUID())","otherHoldId":"\#(UUID())","movedBoulders":0,"flaggedForReview":0}"#
        let (session, base) = StubURLProtocol.session { request in
            (200, Data((request.url?.path().hasSuffix("/preview") == true ? preview : result).utf8))
        }
        return (HoldToolsModel(wallId: wall, client: APIClient(baseURL: base, session: session)), base)
    }

    private func cut(_ tools: HoldToolsModel) async -> HoldSplitPreview? {
        tools.startSplit(hold)
        tools.draw(NormalizedPoint(x: 0.4, y: 0.3))
        tools.draw(NormalizedPoint(x: 0.44, y: 0.36))
        await tools.endStroke()
        guard case .split(_, _, let preview) = tools.step else {
            return nil
        }
        return preview
    }

    private func sent(_ base: URL) throws -> Bool? {
        let request = try #require(StubURLProtocol.recorded(for: base).last)
        let body = try #require(try JSONSerialization.jsonObject(with: request.httpBody ?? Data()) as? [String: Any])
        return body["panelLinksToSmaller"] as? Bool
    }

    @Test func untilPickedItShowsTheServersRuleAndSendsNothing() async throws {
        let (tools, base) = tools(links: 2)
        let preview = try #require(await cut(tools))
        #expect(!tools.serverLinksToSmaller(preview))
        tools.toSmaller = [boulders[0]]
        #expect(!tools.serverLinksToSmaller(preview))
        tools.toSmaller = [boulders[0], boulders[1]]
        #expect(tools.serverLinksToSmaller(preview) && tools.linksToSmaller == nil)
        #expect(await tools.split())
        #expect(try sent(base) == nil)
    }

    @Test(arguments: [false, true])
    func aChoiceStaysWhateverIsTicked_AndIsSent(_ choice: Bool) async throws {
        let (tools, base) = tools(links: 1)
        _ = try #require(await cut(tools))
        tools.linksToSmaller = choice
        tools.toSmaller = choice ? [] : Set(boulders)
        #expect(tools.linksToSmaller == choice)
        #expect(await tools.split())
        #expect(try sent(base) == choice)
    }

    @Test func aNewCutStartsWithoutAChoice_AndWithoutLinksNothingIsSent() async throws {
        let (tools, base) = tools(links: 0)
        _ = try #require(await cut(tools))
        tools.linksToSmaller = true
        tools.cancel()
        #expect(tools.linksToSmaller == nil)
        tools.linksToSmaller = true
        _ = try #require(await cut(tools))
        #expect(tools.linksToSmaller == nil)
        tools.linksToSmaller = true
        #expect(await tools.split())
        #expect(try sent(base) == nil)
    }

    @Test func theQuestionCountsTheHolds() {
        #expect(HoldToolsText.linkQuestion(1) == "The hold is linked to 1 hold on a neighbouring photo. Which part is that hold?")
        #expect(HoldToolsText.linkQuestion(2).hasPrefix("The hold is linked to 2 holds on"))
    }
}
