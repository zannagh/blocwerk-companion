import Foundation
import Testing
@testable import Blocwerk

/// Removing a hold that boulders use asks first.
@MainActor
struct HoldRemovalTests {
    private let ids = HoldBaseInstance.ids

    /// The first hold is used by no boulder, the second only by a historic one, the third by a current one.
    private func session(knows: Bool = true) async -> HoldEditorSession {
        let model = await HoldBaseInstance().model()
        if knows {
            let uses = [ids[1]: [HoldUse(name: "Old", isHistoric: true)], ids[2]: [HoldUse(name: "Crimpy", isHistoric: false)]]
            model.know(HoldUses(uses: uses, known: Set(ids)))
        }
        return HoldEditorSession(model: model, tools: nil)
    }

    private func has(_ session: HoldEditorSession, _ id: UUID) -> Bool {
        session.model.holds.contains { $0.id == id }
    }

    @Test func whatNoCurrentBoulderUsesGoesAtOnce() async throws {
        let session = await session(), model = session.model
        model.add(x: 0.8, y: 0.5)
        let added = try #require(model.selectedId)
        session.choose(.remove)
        for id in [added, ids[0], ids[1]] {
            session.tap(id, at: .zero)
            #expect(session.removal == nil && !has(session, id))
        }
    }

    @Test(arguments: [true, false])
    func aUsedOrUnknownHoldIsAskedAbout(knows: Bool) async {
        let session = await session(knows: knows)
        session.choose(.remove)
        session.tap(ids[2], at: .zero)
        #expect(session.removal?.id == ids[2] && session.model.selectedId == ids[2])
        #expect(!session.model.hasChanges)
    }

    /// The boulders of a linked copy count, and a mark reaches them, but a removal here touches only this copy's.
    @Test func onlyThisCopysBouldersAreAskedAbout() async throws {
        let session = await session(), model = session.model
        let twins = [HoldUse(name: "Across", isHistoric: false)]
        model.know(HoldUses(uses: [ids[0]: twins], copyUses: [:], known: Set(ids)))
        let hold = try #require(model.holds.first)
        #expect(hold.uses(in: model.uses) == 1)
        #expect(HoldEditorText.review(hold.boulders(in: model.uses)) == "1 boulder (Across) is flagged for review when you save.")
        #expect(hold.copyBoulders(in: model.uses) == [])
        session.choose(.remove)
        session.tap(ids[0], at: .zero)
        #expect(session.removal == nil && !has(session, ids[0]))
    }

    @Test func confirmRemovesOnceAndUndoBringsItBack() async {
        let session = await session(), model = session.model
        session.choose(.remove)
        session.tap(ids[2], at: .zero)
        session.confirmRemoval(ids[2])
        // SwiftUI closes the dialog afterwards.
        session.cancelRemoval()
        #expect(!has(session, ids[2]) && model.batch.deleted == [ids[2]] && session.removal == nil)
        session.undo()
        #expect(has(session, ids[2]) && !model.hasChanges && !model.history.canUndo)
    }

    @Test func confirmStillRemovesWhenTheDialogClosedFirst() async {
        let session = await session()
        session.choose(.remove)
        session.tap(ids[2], at: .zero)
        session.cancelRemoval()
        session.confirmRemoval(ids[2])
        #expect(!has(session, ids[2]))
    }

    @Test func cancelFromTheToolLetsGoOfTheHold() async {
        let session = await session()
        session.choose(.remove)
        session.tap(ids[2], at: .zero)
        session.cancelRemoval()
        #expect(session.removal == nil && session.model.selectedId == nil && has(session, ids[2]))
    }

    @Test func cancelFromTheCardKeepsTheHoldPicked() async {
        let session = await session()
        session.tap(ids[2], at: .zero)
        session.askToRemove(ids[2])
        #expect(session.removal?.id == ids[2])
        session.cancelRemoval()
        #expect(session.removal == nil && session.model.selectedId == ids[2])
    }

    @Test func theQuestionEndsWithWhatHappensMeanwhile() async {
        let session = await session(), model = session.model
        model.add(x: 0.8, y: 0.5)
        let interruptions: [@MainActor () async -> Void] = [
            { session.choose(.mark) }, { session.undo() }, { session.redo() }, { session.beginJoinOrCut { _ in } },
            { await session.save() },
        ]
        for interrupt in interruptions {
            session.askToRemove(ids[2])
            #expect(session.removal != nil)
            await interrupt()
            #expect(session.removal == nil && session.removalId == nil)
            session.confirmRemoval()
            #expect(has(session, ids[2]))
        }
    }

    @Test func aHoldThatIsGoneIsNotAskedAbout() async {
        let session = await session()
        session.askToRemove(ids[2])
        session.model.delete(ids[2])
        #expect(session.removal == nil)
    }
}
