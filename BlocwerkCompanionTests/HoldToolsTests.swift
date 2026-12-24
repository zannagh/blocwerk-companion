import Foundation
import Testing
@testable import Blocwerk

@MainActor
struct HoldToolsTests {
    private let wall = UUID(uuidString: "5C97D764-DE30-4729-876A-057113711C6A")!
    private let first = UUID(uuidString: "7A000000-0000-4000-8000-000000000001")!
    private let second = UUID(uuidString: "7A000000-0000-4000-8000-000000000002")!
    private let result = #"{"batchId":"7a000000-0000-4000-8000-0000000000ba","keptHoldId":"7a000000-0000-4000-8000-000000000002","otherHoldId":"7a000000-0000-4000-8000-000000000001","movedBoulders":2,"flaggedForReview":0}"#

    @Test func aMergeKeepsThePickedHoldAndCanBeUndone() async throws {
        let (session, base) = StubURLProtocol.session { [result] request in
            switch request.url?.path().split(separator: "/").suffix(2).joined(separator: "/") {
            case "merge/preview":
                (200, Data(#"{"suggestedKeptId":"7a000000-0000-4000-8000-000000000001","outline":{"outer":[{"x":0.1,"y":0.1},{"x":0.2,"y":0.1},{"x":0.2,"y":0.2}],"holes":[]},"bridged":true,"boulders":{"7a000000-0000-4000-8000-000000000001":2,"7a000000-0000-4000-8000-000000000002":1},"bouldersOnBoth":1}"#.utf8))
            case "holds/merge": (200, Data(result.utf8))
            default: (200, Data(#"{"reverted":true,"originalBatchId":"7a000000-0000-4000-8000-0000000000ba","revertBatchId":null,"conflicts":[],"error":null}"#.utf8))
            }
        }
        let tools = HoldToolsModel(wallId: wall, client: APIClient(baseURL: base, session: session))
        tools.startMerge(first)
        await tools.pickSecond(second)
        guard case .merge(_, _, let preview) = tools.step else {
            Issue.record("no preview")
            return
        }
        #expect(HoldToolsText.mergeSummary(preview, first: first, second: second)
            == "The holds become one; 3 boulders use them (1 both). They do not touch, so the outline bridges the gap.")
        #expect(await tools.merge(keeping: second))
        let merge = try #require(StubURLProtocol.recorded(for: base).last)
        let body = try #require(try JSONSerialization.jsonObject(with: merge.httpBody ?? Data()) as? [String: String])
        #expect(body == ["firstId": "7a000000-0000-4000-8000-000000000002", "secondId": "7a000000-0000-4000-8000-000000000001"])
        #expect(tools.message == "Holds joined; 2 boulders moved onto the hold that stays.")
        // Closed, it leaves the photo free and can still be undone; what the undo says shows again until it is closed.
        #expect(tools.showsPanel)
        tools.putAway()
        #expect(!tools.showsPanel && tools.last != nil)
        #expect(await tools.undo())
        #expect(tools.showsPanel && tools.message == "Undone.")
        tools.putAway()
        #expect(!tools.showsPanel)
        #expect(StubURLProtocol.recorded(for: base).last?.url?.path()
            == "/api/v1/walls/5c97d764-de30-4729-876a-057113711c6a/holds/tools/7a000000-0000-4000-8000-0000000000ba/undo")
    }

    /// The first hold is picked and goes: the second is picked then, and nothing is said about a hold that is gone.
    @Test func afterAMergeTheHoldThatStaysIsPicked() async {
        let (session, base) = StubURLProtocol.session { [result] request in
            request.url?.path().hasSuffix("/preview") == true
                ? (200, Data(#"{"suggestedKeptId":"7a000000-0000-4000-8000-000000000001","outline":{"outer":[],"holes":[]},"bridged":false,"boulders":{},"bouldersOnBoth":0}"#.utf8))
                : (200, Data(result.utf8))
        }
        let left = [second].map {
            PanelHold(
                id: $0, x: 0.5, y: 0.5, radius: 0.02, shapePoints: nil, color: nil, hasProposedColor: false, category: "Hand",
                material: nil, handType: nil, isOnKickboard: false, needsReview: false, isVirtual: false)
        }
        let model = HoldEditorModel(panelId: UUID(), source: PanelHoldSource(
            load: { _ in left },
            save: { _, _ in .saved(PanelHoldSaved(savedIds: [:], retired: [], holds: [])) }))
        let tools = HoldToolsModel(wallId: wall, client: APIClient(baseURL: base, session: session))
        let editor = HoldEditorSession(model: model, tools: tools)
        model.selectedId = first
        tools.startMerge(first)
        await tools.pickSecond(second)
        #expect(await tools.merge(keeping: second))
        await editor.toolMadeChange()
        #expect(model.selectedId == second)
        #expect(!model.selectionGone)
    }

    @Test func aSplitSendsTheStrokeAndThePickedBoulders() async throws {
        let boulder = UUID(uuidString: "7A000000-0000-4000-8000-0000000000B1")!
        let (session, base) = StubURLProtocol.session { [result] request in
            request.url?.path().hasSuffix("/preview") == true
                ? (200, Data(#"{"refusal":null,"larger":null,"smaller":null,"boulders":[{"id":"7a000000-0000-4000-8000-0000000000b1","name":"Arete","isHistoric":false}],"panelLinks":0}"#.utf8))
                : (200, Data(result.utf8))
        }
        let tools = HoldToolsModel(wallId: wall, client: APIClient(baseURL: base, session: session))
        tools.startSplit(first)
        tools.draw(NormalizedPoint(x: 0.4, y: 0.3))
        tools.draw(NormalizedPoint(x: 0.44, y: 0.36))
        await tools.endStroke()
        tools.toSmaller = [boulder]
        #expect(await tools.split())
        let split = try #require(StubURLProtocol.recorded(for: base).last)
        #expect(split.url?.path() == "/api/v1/walls/5c97d764-de30-4729-876a-057113711c6a/holds/7a000000-0000-4000-8000-000000000001/split")
        let body = try #require(try JSONSerialization.jsonObject(with: split.httpBody ?? Data()) as? [String: Any])
        #expect((body["stroke"] as? [[String: Double]])?.count == 2)
        #expect(body["bouldersOnSmallerPart"] as? [String] == ["7a000000-0000-4000-8000-0000000000b1"])
        #expect(body["panelLinksToSmaller"] == nil)
    }

    @Test func aRefusedCutKeepsItsReasonAndALongStrokeIsThinned() throws {
        let json = #"{"refusal":"The cut misses the hold.","larger":null,"smaller":null,"boulders":[]}"#
        let preview = try DocumentDecoder.decode(HoldSplitPreview.self, from: Data(json.utf8))
        #expect(preview.refusal == "The cut misses the hold.")
        let stroke = (0..<500).map { NormalizedPoint(x: Double($0) / 500, y: 0.5) }
        let thinned = HoldToolsText.thinned(stroke)
        #expect(thinned.count == 64)
        #expect(thinned.first == stroke.first)
        #expect(thinned.last == stroke.last)
    }

    @Test func aRefusedCutGoesBackToDrawing() async throws {
        let (session, base) = StubURLProtocol.session { _ in
            (200, Data(#"{"refusal":"The cut misses the hold.","larger":null,"smaller":null,"boulders":[]}"#.utf8))
        }
        let tools = HoldToolsModel(wallId: wall, client: APIClient(baseURL: base, session: session))
        tools.startSplit(first)
        tools.draw(NormalizedPoint(x: 0.1, y: 0.1))
        tools.draw(NormalizedPoint(x: 0.2, y: 0.2))
        await tools.endStroke()
        #expect(tools.step == .drawing(first, []))
        #expect(tools.message == "The cut misses the hold.")
    }
}
