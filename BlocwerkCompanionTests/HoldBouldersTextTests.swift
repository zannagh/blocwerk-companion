import Foundation
import Testing
@testable import Blocwerk

/// What the editor says about the boulders a removal or a "Changed" mark touches.
@MainActor
struct HoldBouldersTextTests {
    private func boulders(_ count: Int, historic: Bool = false) -> [HoldUse] {
        (0..<count).map { HoldUse(name: "B\($0 + 1)", isHistoric: historic) }
    }

    @Test func theTitleNamesTheHold() {
        var hold = EditedHold(x: 0, y: 0)
        #expect(HoldEditorText.removalTitle(hold) == "Remove a hold without a colour?")
        hold.color = "red"
        #expect(HoldEditorText.removalTitle(hold) == "Remove the red hold?")
        hold.name = "Big jug"
        #expect(HoldEditorText.removalTitle(hold) == "Remove “Big jug”?")
    }

    @Test func aRemovalSaysWhichBouldersBecomeHistoric() {
        let end = " Undo or Discard takes it back until then."
        let one = HoldEditorText.removalMessage(boulders(1) + boulders(2, historic: true))
        #expect(one == "1 boulder (B1) becomes historic when you save." + end)
        #expect(HoldEditorText.removalMessage(boulders(5)) == "5 boulders (B1, B2, B3, B4, B5) become historic when you save." + end)
        #expect(HoldEditorText.removalMessage(boulders(6)) == "6 boulders become historic when you save." + end)
        #expect(HoldEditorText.removalMessage(nil)
            == "Which boulders use it is not known here. Those that do become historic when you save." + end)
    }

    @Test func aMarkSaysWhichBouldersAreFlagged() {
        #expect(HoldEditorText.review(boulders(1, historic: true)) == "1 boulder (B1) is flagged for review when you save.")
        #expect(HoldEditorText.review(boulders(2)) == "2 boulders (B1, B2) are flagged for review when you save.")
        #expect(HoldEditorText.review(boulders(6)) == "6 boulders are flagged for review when you save.")
        #expect(HoldEditorText.review([]) == "No boulder uses it, so none is flagged.")
        #expect(HoldEditorText.review(nil) == "Which boulders use it is not known here.")
    }

    @Test func theCardListsTheBouldersByName() {
        #expect(HoldEditorText.boulderList(nil) == nil && HoldEditorText.boulderList([]) == nil)
        #expect(HoldEditorText.boulderList(boulders(1)) == "B1")
        #expect(HoldEditorText.boulderList(boulders(1, historic: true)) == "B1 (historic)")
        let ten = (1...10).map { "B\($0)" }.joined(separator: "\n")
        #expect(HoldEditorText.boulderList(boulders(10)) == ten)
        #expect(HoldEditorText.boulderList(boulders(11)) == ten + "\nand 1 more")
    }

    @Test func theMarkToolSaysItOfTheHoldMarkedLast() async {
        let ids = HoldBaseInstance.ids
        let model = await HoldBaseInstance().model()
        model.know(HoldUses(counts: [ids[0]: 1], known: Set(ids)))
        let session = HoldEditorSession(model: model, tools: nil)
        session.choose(.mark)
        session.tap(ids[0], at: .zero)
        #expect(session.markNotice == "The red hold: 1 boulder (Boulder 1) is flagged for review when you save.")
        model.rename(ids[1], to: "Big jug")
        session.tap(ids[1], at: .zero)
        #expect(session.markNotice == "“Big jug”: No boulder uses it, so none is flagged.")
        // Unmarking the last one says nothing, and nothing goes through the model's notice.
        session.tap(ids[1], at: .zero)
        #expect(session.markNotice == nil && model.notice == nil)
        session.tap(ids[2], at: .zero)
        session.choose(.select)
        #expect(session.markNotice == nil)
    }

    @Test func madeUpCountsAreNamedByNumber() {
        let id = UUID()
        let uses = HoldUses(counts: [id: 2], known: [id])
        #expect(uses.boulders(of: id)?.map(\.name) == ["Boulder 1", "Boulder 2"])
        #expect(uses.of(id) == 2 && uses.most == 2)
        #expect(EditedHold(x: 0, y: 0).boulders(in: nil) == [])
    }
}
