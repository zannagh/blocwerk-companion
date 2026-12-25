import Foundation
import Synchronization
import Testing
import UIKit
@testable import Blocwerk

/// Making a virtual hold real and joining two: what is sent, what can be tapped, and what is left afterwards.
@MainActor
final class HoldVirtualToolsTests {
    private let wall = UUID(uuidString: "5C97D764-DE30-4729-876A-057113711C6A")!
    /// Two virtual holds, then two that are on the photo.
    private let ids = (1...4).map { UUID(uuidString: "7A000000-0000-4000-8000-00000000000\($0)")! }
    private let path = "/api/v1/walls/5c97d764-de30-4729-876a-057113711c6a/holds/"
    private let loads = Mutex(0)

    private var holds: [PanelHold] {
        ids.enumerated().map { index, id in
            PanelHold(
                id: id, x: 0.2 * Double(index + 1), y: 0.5, radius: 0.02, shapePoints: nil, color: nil, hasProposedColor: false,
                category: "Hand", material: nil, handType: nil, isOnKickboard: false, needsReview: false, isVirtual: index < 2)
        }
    }

    /// An editor whose instance answers the virtual holds' calls with `status`, and every merge as made.
    private func editor(status: Int = 200) async -> (HoldEditorSession, HoldToolsModel, URL) {
        let left = #"{"holdId":"\#(ids[0].uuidString)"}"#
        let merged = #"{"batchId":"\#(UUID())","keptHoldId":"\#(ids[2])","otherHoldId":"\#(ids[3])","movedBoulders":0,"flaggedForReview":0}"#
        let preview = #"{"suggestedKeptId":"\#(ids[2])","outline":{"outer":[],"holes":[]},"bridged":false,"boulders":{},"bouldersOnBoth":0}"#
        let (session, base) = StubURLProtocol.session { request in
            let path = request.url?.path() ?? ""
            if path.hasSuffix("merge/preview") {
                return (200, Data(preview.utf8))
            }
            if path.hasSuffix("merge") {
                return (200, Data(merged.utf8))
            }
            return (status, Data((status == 200 ? left : #"{"message":"That hold is not virtual."}"#).utf8))
        }
        let loaded = holds
        let model = HoldEditorModel(panelId: UUID(), source: PanelHoldSource(
            load: { [self] _ in
                loads.withLock { $0 += 1 }
                return loaded
            },
            save: { _, _ in .saved(PanelHoldSaved(savedIds: [:], retired: [], holds: [])) }))
        await model.load()
        let tools = HoldToolsModel(wallId: wall, client: APIClient(baseURL: base, session: session))
        let editor = HoldEditorSession(model: model, tools: tools)
        editor.choose(.shape)
        model.selectedId = ids[0]
        return (editor, tools, base)
    }

    private func sent(_ base: URL) throws -> (path: String?, body: [String: String]) {
        let request = try #require(StubURLProtocol.recorded(for: base).last)
        let body = try #require(try JSONSerialization.jsonObject(with: request.httpBody ?? Data()) as? [String: String])
        return (request.url?.path(), body)
    }

    private func hold(_ index: Int, _ editor: HoldEditorSession) -> EditedHold {
        editor.model.holds[index]
    }

    @Test func madeRealWhereItIs() async throws {
        let (editor, tools, base) = await editor()
        tools.startMakeReal(ids[0])
        #expect(editor.isToolBusy && tools.showsPanel)
        #expect(await tools.makeReal())
        let request = try sent(base)
        #expect(request.path == path + "\(ids[0].uuidString.lowercased())/make-actual")
        #expect(request.body == [:])
        #expect(tools.message == "The hold is real now." && tools.last == nil && tools.step == .idle)
        await editor.toolMadeChange()
        #expect(editor.model.selectedId == ids[0] && loads.withLock { $0 } == 2)
    }

    @Test func madeOneWithTheTappedHold_AndAnOlderUndoIsGone() async throws {
        let (editor, tools, base) = await editor()
        tools.startMerge(ids[2])
        await tools.pickSecond(ids[3])
        #expect(await tools.merge(keeping: ids[2]))
        #expect(tools.last != nil)
        tools.startMakeReal(ids[0])
        editor.tap(ids[2], at: .zero)
        #expect(await tools.makeReal())
        #expect(try sent(base).body == ["detectedHoldId": ids[2].uuidString.lowercased()])
        #expect(tools.message == "The two are one hold now." && tools.last == nil)
        editor.model.selectedId = nil
        await editor.toolMadeChange()
        #expect(editor.model.selectedId == ids[0] && tools.leftHoldId == nil)
    }

    @Test func twoVirtualHoldsAreJoined() async throws {
        let (editor, tools, base) = await editor()
        tools.startVirtualJoin(ids[0])
        editor.tap(ids[1], at: .zero)
        #expect(tools.step == .joiningVirtual(first: ids[0], second: ids[1]))
        #expect(await tools.joinVirtual())
        let request = try sent(base)
        #expect(request.path == path + "join-virtual")
        #expect(request.body == ["firstId": ids[0].uuidString.lowercased(), "secondId": ids[1].uuidString.lowercased()])
        #expect(tools.message == "The virtual holds are joined." && tools.last == nil)
        await editor.toolMadeChange()
        #expect(editor.model.selectedId == ids[0] && loads.withLock { $0 } == 2)
    }

    @Test(arguments: [400, 403])
    func aRefusalKeepsItsWords(_ status: Int) async {
        let (_, tools, _) = await editor(status: status)
        tools.startMakeReal(ids[0])
        #expect(await !tools.makeReal())
        #expect(tools.message == "That hold is not virtual." && tools.step == .idle && tools.leftHoldId == nil)
    }

    @Test func aLostAnswerIsNotSentAgain() async {
        let (_, tools, base) = await editor(status: StubURLProtocol.offline)
        tools.startVirtualJoin(ids[0])
        tools.step = .joiningVirtual(first: ids[0], second: ids[1])
        #expect(await !tools.joinVirtual())
        #expect(tools.message?.hasPrefix("Something went wrong") == true && tools.step == .idle)
        #expect(StubURLProtocol.recorded(for: base).count == 1)
    }

    @Test func whatCanBeTappedInEachStep() async {
        let (editor, _, _) = await editor()
        var state = HoldStageState(holds: editor.model.holds, selectedId: ids[0])
        state.toolStep = .makingReal(ids[0], on: nil)
        #expect(state.tappable.map(\.id) == [ids[2], ids[3]])
        state.toolStep = .makingReal(ids[0], on: ids[2])
        #expect(state.tappable.map(\.id) == [ids[2], ids[3]])
        state.toolStep = .pickingVirtual(ids[0])
        #expect(state.tappable.map(\.id) == [ids[1]])
        state.toolStep = .joiningVirtual(first: ids[0], second: ids[1])
        #expect(state.tappable.isEmpty)
    }

    @Test func theSecondHoldIsPickedChangedAndTakenBack() async {
        let (editor, tools, _) = await editor()
        tools.startMakeReal(ids[0])
        editor.tap(ids[1], at: .zero)
        editor.tap(nil, at: .zero)
        #expect(tools.step == .makingReal(ids[0], on: nil))
        editor.tap(ids[2], at: .zero)
        #expect(tools.step == .makingReal(ids[0], on: ids[2]))
        editor.tap(ids[3], at: .zero)
        #expect(tools.step == .makingReal(ids[0], on: ids[3]))
        #expect(HoldToolsDrawing.strokes(tools.step, holds: editor.model.holds, size: CGSize(width: 100, height: 100)).count == 1)
        editor.tap(ids[3], at: .zero)
        #expect(tools.step == .makingReal(ids[0], on: nil) && editor.model.selectedId == ids[0])
        tools.cancel()
        #expect(!editor.isToolBusy)
    }

    /// A square photo of 800 points in a stage of 400 by 800: the card grows with the second tap, and what was tapped is
    /// seen above it, not the first hold. With the tap taken back it is the first one again.
    @Test func theTappedHoldStaysInSightAboveTheQuestion() async throws {
        let (editor, _, _) = await editor()
        let stage = HoldStageView(session: editor)
        stage.frame = CGRect(x: 0, y: 0, width: 400, height: 800)
        let photo = UIGraphicsImageRenderer(size: CGSize(width: 100, height: 100)).image { _ in }
        func show(_ step: HoldToolsModel.Step, card: CGFloat) async {
            stage.show(photo, HoldStageState(
                holds: editor.model.holds, selectedId: ids[0], toolStep: step, followsSelection: true, obscuredBottom: card))
            stage.layoutIfNeeded()
            await stage.flight?.value
        }
        func isSeen(_ index: Int, above card: CGFloat) throws -> Bool {
            let hold = hold(index, editor)
            let spot = try #require(stage.viewport?.screen(CGPoint(x: hold.x, y: hold.y)))
            return CGRect(x: 0, y: 0, width: 400, height: 800 - card).contains(spot)
        }
        await show(.makingReal(ids[0], on: nil), card: 300)
        #expect(try isSeen(0, above: 300))
        // The step is known before the card has its new height.
        await show(.makingReal(ids[0], on: ids[3]), card: 300)
        await show(.makingReal(ids[0], on: ids[3]), card: 500)
        #expect(try isSeen(3, above: 500))
        await show(.makingReal(ids[0], on: nil), card: 300)
        #expect(try isSeen(0, above: 300))
        await show(.joiningVirtual(first: ids[0], second: ids[1]), card: 500)
        #expect(try isSeen(1, above: 500))
    }

    @Test func onlyAnotherVirtualHoldIsJoined() async {
        let (editor, tools, _) = await editor()
        tools.startVirtualJoin(ids[0])
        for id in [ids[0], ids[2]] {
            tools.pick(hold(ids.firstIndex(of: id)!, editor))
        }
        #expect(tools.step == .pickingVirtual(ids[0]))
    }

    @Test func theSheetsRows() async {
        let (editor, _, _) = await editor()
        let all = editor.model.holds
        func rows(_ index: Int, among holds: [EditedHold]? = nil, changed: Bool = false, takes: Bool = true) -> HoldShapeRows {
            HoldShapeRows(selected: all[index], holds: holds ?? all, hasChanges: changed, hasTools: true, takesVirtual: takes)
        }
        let normal = rows(2), virtual = rows(0), unsaved = rows(0, changed: true), old = rows(0, takes: false)
        #expect(!normal.isForVirtual && normal.holdId == ids[2] && normal.note == nil)
        #expect(virtual.isForVirtual && virtual.holdId == ids[0] && virtual.hasOtherVirtual && virtual.note == nil)
        #expect(unsaved.isForVirtual && unsaved.holdId == nil && unsaved.note == HoldToolsText.saveFirst)
        #expect(!old.isForVirtual && old.holdId == nil && old.note == "A virtual hold cannot be cut or joined here.")
        let alone = rows(0, among: [all[0], all[2]])
        #expect(alone.holdId == ids[0] && !alone.hasOtherVirtual && alone.note == HoldToolsText.noOtherVirtual)
        let without = HoldShapeRows(selected: all[0], holds: all, hasChanges: false, hasTools: false, takesVirtual: true)
        #expect(!without.isForVirtual && without.holdId == nil && without.note == "Cutting and joining need your instance.")
    }
}
