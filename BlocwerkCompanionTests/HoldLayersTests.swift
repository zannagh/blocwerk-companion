import CoreGraphics
import Foundation
import Testing
@testable import Blocwerk

/// The Layers sheet: what it says of a highlight, its switches, and where the holds' names go.
@MainActor
struct HoldLayersTests {
    private static let ids = (0..<3).map { _ in UUID() }

    private func hold(_ index: Int, _ kind: PanelHoldChange.Kind?) -> PanelHold {
        PanelHold(
            id: Self.ids[index], x: 0.2 + 0.3 * Double(index), y: 0.5, radius: 0.02, shapePoints: nil, color: "blue",
            hasProposedColor: false, category: "Hand", material: nil, handType: nil, isOnKickboard: false, needsReview: false,
            isVirtual: false, change: kind.map { PanelHoldChange(kind: $0, text: "\($0)") })
    }

    private func session(_ holds: [PanelHold], after previous: HoldEditorSession? = nil) async -> HoldEditorSession {
        let model = HoldEditorModel(panelId: UUID(), source: PanelHoldSource(
            load: { _ in holds },
            save: { _, _ in .saved(PanelHoldSaved(savedIds: [:], retired: [], holds: [])) }))
        await model.load()
        return HoldEditorSession(model: model, tools: nil, after: previous)
    }

    @Test func theSheetCountsTheHoldsOfAHighlight() async {
        let changes = await session([hold(0, .new), hold(1, .notFound), hold(2, nil)]).highlights[0]
        #expect(changes.count == 2)
        #expect(!changes.isEmpty)
        #expect(changes.chips.map(\.key) == ["new", "moved", "changed", "lost"])
        #expect(changes.chips.map(\.count) == [1, 0, 0, 1])
        let none = await session([hold(2, nil)]).highlights[0]
        #expect(none.count == 0)
        #expect(none.isEmpty)
    }

    @Test func choosingTheHighlightThatIsOnKeepsItsWalk() async {
        let session = await session([hold(0, .new), hold(1, .moved)])
        session.show(.changes)
        session.walk(1)
        session.show(.changes)
        #expect(session.highlight.current == Self.ids[0])
        session.show(nil)
        #expect(!session.highlight.isOn)
    }

    @Test func holdsNotFoundAgainShowWithTheirSwitch() async {
        let session = await session([hold(0, .new), hold(1, .notFound)])
        #expect(session.notFoundCount == 1)
        #expect(session.shownHolds.map(\.id) == [Self.ids[0]])
        session.layers.notFound = true
        #expect(session.shownHolds.map(\.id) == [Self.ids[0], Self.ids[1]])
    }

    @Test func anotherPhotoKeepsTheSwitches() async {
        let first = await session([hold(0, .new)])
        #expect(first.layers == HoldLayers(outlines: true, names: false, notFound: false))
        first.layers = HoldLayers(outlines: false, names: true, notFound: true)
        let next = await session([hold(1, nil)], after: first)
        #expect(next.layers == first.layers)
    }

    @Test func underAHighlightOnlyBrightHoldsHaveTheirNames() {
        let holds = [hold(0, .new), hold(1, nil), hold(2, .new)].map { EditedHold($0) }
        var state = HoldStageState(holds: holds, selectedId: Self.ids[2], showsNames: true)
        #expect(state.named.map(\.id) == [Self.ids[0], Self.ids[1]])
        state.lit = [Self.ids[0]: HighlightLook(color: .white, dash: [], sign: .plus)]
        #expect(state.named.map(\.id) == [Self.ids[0]])
        state.showsNames = false
        #expect(state.named.isEmpty)
    }

    @Test func aNameThatWouldOverlapALargerHoldsNameIsLeftOut() {
        let placed = HoldNames.placed(
            [
                ("small", CGRect(x: 10, y: 100, width: 10, height: 10)),
                ("large", CGRect(x: 0, y: 100, width: 30, height: 30)),
                ("apart", CGRect(x: 200, y: 100, width: 10, height: 10)),
            ],
            size: { _ in CGSize(width: 40, height: 14) })
        #expect(placed.map(\.name) == ["large", "apart"])
        // Centred just above its hold.
        #expect(placed[0].frame == CGRect(x: -5, y: 86, width: 40, height: 14))
    }

    @Test func thePickedHoldsNameHasItsPlaceFirst() {
        let placed = HoldNames.placed(
            [("other", CGRect(x: 0, y: 100, width: 30, height: 30))], taken: [CGRect(x: 0, y: 90, width: 20, height: 14)],
            size: { _ in CGSize(width: 40, height: 14) })
        #expect(placed.isEmpty)
    }
}
