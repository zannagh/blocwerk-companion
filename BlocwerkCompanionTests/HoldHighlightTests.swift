import Foundation
import SwiftUI
import Testing
@testable import Blocwerk

/// The highlight "Changes": what is bright, the walk through it, and which holds are on the photo at all.
@MainActor
struct HoldHighlightTests {
    private static let ids = (0..<5).map { _ in UUID() }

    private func hold(_ index: Int, x: Double, y: Double, _ kind: PanelHoldChange.Kind?) -> PanelHold {
        PanelHold(
            id: Self.ids[index], x: x, y: y, radius: 0.02, shapePoints: nil, color: "blue", hasProposedColor: false, category: "Hand",
            material: nil, handType: nil, isOnKickboard: false, needsReview: false, isVirtual: false,
            change: kind.map { PanelHoldChange(kind: $0, text: "\($0) \(index)") })
    }

    /// Two in the first row, two in the second, and one that stayed as it was.
    private func session(_ holds: [PanelHold]? = nil) async -> HoldEditorSession {
        let loaded = holds ?? [
            hold(0, x: 0.8, y: 0.05, .new), hold(1, x: 0.2, y: 0.06, .moved), hold(2, x: 0.3, y: 0.15, .new),
            hold(3, x: 0.7, y: 0.14, .notFound), hold(4, x: 0.5, y: 0.5, nil),
        ]
        let model = HoldEditorModel(panelId: UUID(), source: PanelHoldSource(
            load: { _ in loaded },
            save: { _, _ in .saved(PanelHoldSaved(savedIds: [:], retired: [], holds: [])) }))
        await model.load()
        return HoldEditorSession(model: model, tools: nil)
    }

    private func look(_ chip: String, in session: HoldEditorSession) throws -> HighlightLook {
        try #require(session.highlights.flatMap(\.chips).first { $0.key == chip }).look
    }

    @Test func theInstanceSaysTheChangeAndAnUnknownKindIsNone() throws {
        func read(_ change: String) throws -> PanelHold {
            try JSONDecoder().decode(PanelHold.self, from: Data("""
            {"id":"\(Self.ids[0])","x":0.1,"y":0.2,"radius":0.02,"hasProposedColor":false,"category":"Hand","isOnKickboard":false,
             "needsReview":false,"isVirtual":false\(change)}
            """.utf8))
        }
        #expect(try read(#","change":{"kind":"Moved","text":"Moved 6 cm"}"#).change == PanelHoldChange(kind: .moved, text: "Moved 6 cm"))
        #expect(try read(#","change":{"kind":"Melted","text":"Melted"}"#).change?.kind == nil)
        #expect(try read(#","change":null"#).change == nil)
        #expect(try read("").change == nil)
    }

    @Test func theWalkGoesAlongTheRowsThereAndBackAndRound() async {
        let session = await session()
        session.choose(.colour)
        session.show(.changes)
        #expect(session.walkLines == ("4 holds changed", "Go through them one by one"))
        var seen: [UUID?] = []
        for _ in 0..<5 {
            session.walk(1)
            seen.append(session.model.selectedId)
        }
        #expect(seen == [1, 0, 3, 2, 1].map { Self.ids[$0] })
        #expect(session.tool == .select)
        #expect(session.walkLines == ("1 of 4", "moved 1"))
        session.walk(-1)
        #expect(session.model.selectedId == Self.ids[2])
    }

    @Test func aTappedHoldIsWhereTheWalkGoesOnAndASettledOneLeavesItsPlace() async {
        let session = await session()
        session.show(.changes)
        session.tap(Self.ids[0], at: .zero)
        #expect(session.walkLines.first == "2 of 4")
        session.model.delete(Self.ids[0])
        #expect(session.walkLines.first == "3 holds changed")
        session.walk(1)
        #expect(session.model.selectedId == Self.ids[3])
    }

    @Test func oneKindAloneAndAllAgainOnceItIsSettled() async throws {
        let session = await session()
        session.highlight.choose("moved", of: .changes)
        let moved = try look("moved", in: session)
        #expect(session.lit == [Self.ids[1]: moved])
        #expect(session.walkLines.first == "1 hold moved")
        session.model.delete(Self.ids[1])
        #expect(session.lit?.count == 3)
        #expect(session.walkLines.first == "3 holds changed")
        session.highlight.choose("new", of: .changes)
        #expect(session.lit?.count == 2)
        session.highlight.choose("new", of: .changes)
        #expect(session.lit?.count == 3)
        session.highlight.stop()
        #expect(session.lit == nil)
    }

    @Test func aHoldThatWasNotFoundShowsOnlyWhereItIsAskedFor() async {
        let session = await session()
        let lost = Self.ids[3]
        func shows() -> Bool {
            session.shownHolds.contains { $0.id == lost }
        }
        #expect(!shows())
        #expect(session.shownHolds.count == 4)
        session.show(.changes)
        #expect(shows())
        session.highlight.choose("new", of: .changes)
        #expect(!shows())
        session.model.selectedId = lost
        #expect(shows())
        session.model.change(lost) { $0.color = "red" }
        session.model.selectedId = nil
        #expect(shows(), "an edit that is not saved yet went out of sight")
        session.undo()
        session.model.toggleMarked(lost)
        #expect(shows())
    }

    @Test func withNothingLeftToHighlightThePhotoIsNotDarkened() async {
        let settled = await session([hold(1, x: 0.2, y: 0.06, .moved), hold(4, x: 0.5, y: 0.5, nil)])
        settled.show(.changes)
        #expect(settled.lit?.count == 1)
        settled.model.delete(Self.ids[1])
        #expect(settled.lit == nil)
        #expect(settled.shownHolds.map(\.id) == [Self.ids[4]])
        #expect(settled.walkLines == ("0 holds changed", "Nothing is left to look at"))
        settled.walk(1)
        #expect(settled.model.selectedId == nil)

        let other = await session([hold(4, x: 0.5, y: 0.5, nil)])
        other.highlight = settled.highlight.onAnotherPhoto
        #expect(other.isHighlighting)
        #expect(other.lit == nil)
        #expect(other.shownHolds.count == 1)
    }

    @Test func aStepOfTheWalkEndsADragAnotherFingerHolds() async {
        let session = await session()
        session.show(.changes)
        session.walk(1)
        #expect(session.beginDrag(at: CGPoint(x: 0.2, y: 0.06), onPicked: true))
        // To the end of the second row, clear of the hold at 0.3: the next one is the first of the walk.
        session.drag(to: CGPoint(x: 0.25, y: 0.2))
        session.walk(1)
        session.drag(to: CGPoint(x: 0.4, y: 0.3))
        session.endDrag()
        #expect(session.model.selected?.id == Self.ids[0])
        #expect(session.model.selected?.x == 0.8)
        #expect(session.model.batch.updated.map(\.id) == [Self.ids[1]])
    }

    @Test func anUnsavedEditKeepsItsLineUnderAHighlight() async {
        let session = await session()
        session.model.change(Self.ids[4]) { $0.color = "red" }
        session.model.toggleMarked(Self.ids[2])
        #expect(session.unsaved == [Self.ids[4], Self.ids[2]])
    }

    @Test func anAddedHoldIsNewOnlyWhereTheLastUpdateLeftSomething() async {
        let updated = await session()
        updated.model.add(x: 0.5, y: 0.9)
        #expect(updated.highlights[0].chips.first { $0.key == "new" }?.count == 3)
        let untouched = await session([hold(4, x: 0.5, y: 0.5, nil)])
        untouched.model.add(x: 0.5, y: 0.9)
        #expect(untouched.highlights[0].isEmpty)
    }

    @Test func anotherPhotoKeepsTheHighlightAndStartsTheWalkAnew() async {
        let session = await session()
        session.highlight.choose("new", of: .changes)
        session.walk(1)
        let next = session.highlight.onAnotherPhoto
        #expect(next.isOn)
        #expect(next.only == "new")
        #expect(next.current == nil)
    }

    @Test func signsNeverTouchAndASmallHoldGetsNone() {
        func mark(_ x: CGFloat, _ side: CGFloat) -> HoldHighlightMark {
            HoldHighlightMark(look: HighlightLook(color: .white, dash: [], sign: .plus), path: Path(CGRect(x: x, y: 0, width: side, height: side)))
        }
        let signed = HoldHighlightDrawing.signed([mark(0, 20), mark(4, 30), mark(200, 14), mark(300, 16)])
        #expect(signed.map(\.box.minX) == [4, 300])
    }
}
