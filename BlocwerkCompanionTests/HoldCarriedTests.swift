import CoreGraphics
import Foundation
import Testing
@testable import Blocwerk

/// What sits on a hold moves with it. The second hold sits on the first, the third on the second, at 0.2, 0.4 and 0.6.
@MainActor
struct HoldCarriedTests {
    private let ids = HoldBaseInstance.ids

    private func session() async -> HoldEditorSession {
        let model = await HoldBaseInstance(bases: [ids[1]: ids[0], ids[2]: ids[1]]).model()
        model.selectedId = ids[0]
        return HoldEditorSession(model: model, tools: nil)
    }

    private func drag(_ session: HoldEditorSession, to x: Double) {
        session.drag(to: CGPoint(x: x, y: 0.5))
    }

    private func places(_ session: HoldEditorSession) -> [Double] {
        session.model.holds.map { ($0.x * 1_000).rounded() / 1_000 }
    }

    private func begin(_ session: HoldEditorSession) -> Bool {
        session.beginDrag(at: CGPoint(x: 0.2, y: 0.5), onPicked: true)
    }

    @Test func thePileMovesAndEachStopsAtTheEdge() async {
        let session = await session()
        #expect(begin(session))
        #expect(session.carried == [ids[1], ids[2]])
        drag(session, to: 0.7)
        #expect(places(session) == [0.7, 0.9, 1])
        // Each is counted from its own start, so the edge does not squeeze the pile for good.
        drag(session, to: 0.3)
        #expect(places(session) == [0.3, 0.5, 0.7])
        // The others go as far as the picked hold really went.
        drag(session, to: -0.5)
        #expect(places(session) == [0, 0.2, 0.4])
        session.endDrag()
        #expect(session.carried.isEmpty)
        session.undo()
        #expect(places(session) == [0.2, 0.4, 0.6] && !session.model.history.canUndo)
    }

    @Test func aSecondFingerPutsAllBack() async {
        let session = await session()
        #expect(begin(session))
        drag(session, to: 0.5)
        session.cancelDrag()
        #expect(!session.model.hasChanges && session.carried.isEmpty && !session.model.history.canUndo)
    }

    /// The layer of the other holds is redrawn when this changes, so it may not while the finger moves.
    @Test func theOtherHoldsStayEqualWhileDragging() async {
        let session = await session()
        session.show(.usage)
        session.model.know(HoldUses(counts: [ids[0]: 1, ids[1]: 2], known: Set(ids)))
        func state() -> HoldStageState {
            HoldStageState(
                holds: session.shownHolds, selectedId: ids[0], carried: session.carried, marked: session.model.marked,
                lit: session.lit, numbers: session.numbers, unsaved: session.unsaved)
        }
        #expect(state().others.map(\.id) == [ids[1], ids[2]])
        #expect(begin(session))
        drag(session, to: 0.3)
        let first = state()
        drag(session, to: 0.35)
        let second = state()
        #expect(first.others.isEmpty && first.others == second.others)
        #expect(first.lit == second.lit && first.numbers == second.numbers && first.unsaved == second.unsaved)
        #expect(first.marked == second.marked)
    }
}
