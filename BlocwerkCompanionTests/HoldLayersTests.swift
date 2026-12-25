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

    /// A store of its own, empty: what another test or an earlier run switched on does not count.
    private static func emptyStore() -> UserDefaults {
        let name = "HoldLayersTests-\(UUID().uuidString)"
        let store = UserDefaults(suiteName: name)!
        store.removePersistentDomain(forName: name)
        return store
    }

    private func session(
        _ holds: [PanelHold], after previous: HoldEditorSession? = nil, store: UserDefaults = emptyStore()
    ) async -> HoldEditorSession {
        let model = HoldEditorModel(panelId: UUID(), source: PanelHoldSource(
            load: { _ in holds },
            save: { _, _ in .saved(PanelHoldSaved(savedIds: [:], retired: [], holds: [])) }))
        await model.load()
        return HoldEditorSession(model: model, tools: nil, after: previous, store: store)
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

    @Test func theNamesAndPullDirectionsAreKeptForTheNextVisit() async {
        let store = Self.emptyStore()
        let first = await session([hold(0, nil)], store: store)
        #expect(first.layers == HoldLayers())
        #expect(!first.layers.names && !first.layers.pulls)
        first.layers = HoldLayers(outlines: false, names: true, pulls: true, heat: true, notFound: true)
        let next = await session([hold(0, nil)], store: store)
        #expect(next.layers == HoldLayers(names: true, pulls: true))
        next.layers.names = false
        let third = await session([hold(0, nil)], store: store)
        #expect(third.layers == HoldLayers(pulls: true))
    }

    @Test func theSheetSaysHowManyHoldsThereAre() {
        func holds(_ hands: Int, _ feet: Int, uncoloured: Int = 0) -> [EditedHold] {
            (0..<hands + feet).map { index in
                var hold = EditedHold(x: 0.5, y: 0.5, category: index < hands ? "Hand" : "Foot")
                hold.color = index < uncoloured ? nil : "red"
                return hold
            }
        }
        #expect(HoldEditorText.holdCount(holds(82, 14, uncoloured: 5)) == "82 hand holds, 14 foot holds, 5 without a colour")
        #expect(HoldEditorText.holdCount(holds(1, 1, uncoloured: 1)) == "1 hand hold, 1 foot hold, 1 without a colour")
        #expect(HoldEditorText.holdCount(holds(2, 0)) == "2 hand holds")
        #expect(HoldEditorText.holdCount(holds(0, 3)) == "3 foot holds")
        #expect(HoldEditorText.holdCount([]) == "No holds yet")
    }

    @Test func underAHighlightOnlyBrightHoldsHaveTheirNames() {
        let holds = [hold(0, .new), hold(1, nil), hold(2, .new)].map { EditedHold($0) }
        var state = HoldStageState(holds: holds, selectedId: Self.ids[2], showsNames: true)
        #expect(state.named.map(\.id) == [Self.ids[0], Self.ids[1]])
        state.lit = [Self.ids[0]: HighlightLook(color: .white, dash: [], sign: .plus)]
        #expect(state.named.map(\.id) == [Self.ids[0]])
        // A thin line in the dark is not bright.
        state.lit?[Self.ids[1]] = HighlightLook(color: .white, dash: [2, 3], sign: nil, isFaint: true)
        #expect(state.named.map(\.id) == [Self.ids[0]])
        state.showsNames = false
        #expect(state.named.isEmpty)
    }

    @Test func theOthersNamesMakeRoomOnceTheMovedOrRenamedHoldRests() async {
        let session = await session([hold(0, nil), hold(1, nil)])
        let model = session.model
        session.layers.names = true
        model.selectedId = Self.ids[0]
        let view = HoldLayerView()
        func state() -> HoldStageState {
            HoldStageState(
                holds: model.holds, selectedId: model.selectedId, showsNames: true, isEditingPicked: model.isEditingSelected)
        }
        let viewport = StageViewport(photo: CGSize(width: 1000, height: 1000), view: CGSize(width: 400, height: 400))
        view.show(state(), viewport: viewport)
        #expect(!view.hasStaleNames(for: state()))

        #expect(session.beginDrag(at: CGPoint(x: 0.2, y: 0.5), onPicked: true))
        session.drag(to: CGPoint(x: 0.4, y: 0.5))
        #expect(!view.hasStaleNames(for: state()), "redrawn while the finger is down")
        session.endDrag()
        #expect(view.hasStaleNames(for: state()))
        view.show(state(), viewport: viewport)

        model.rename(Self.ids[0], to: "Jug")
        #expect(!view.hasStaleNames(for: state()), "redrawn while the name is typed")
        model.endTyping()
        #expect(view.hasStaleNames(for: state()))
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
