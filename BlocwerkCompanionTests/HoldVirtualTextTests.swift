import Foundation
import Testing
@testable import Blocwerk

/// The questions about virtual holds.
struct HoldVirtualTextTests {
    private let one = [HoldUse(name: "A", isHistoric: false)]
    private let two = [HoldUse(name: "A", isHistoric: false), HoldUse(name: "B", isHistoric: true)]
    private let unknown = "Which boulders use it is not known here."
    private let marked = "The hold is marked as changed; no boulder is flagged."
    private let forGood = "This cannot be undone."

    @Test func makingItReal() {
        #expect(HoldToolsText.makeReal(two) == [
            "Is this hold on the photo too? Tap it, and the virtual hold takes its place and look.",
            "Otherwise it becomes a normal hold where it is.", "2 boulders (A, B) keep using it.", forGood,
        ])
        #expect(HoldToolsText.makeReal(one)[2] == "1 boulder (A) keeps using it.")
        #expect(HoldToolsText.makeReal([])[2] == "No boulder uses it.")
        #expect(HoldToolsText.makeReal(nil)[2] == unknown)
    }

    @Test func makingTheTwoOne() {
        let start = "The virtual hold takes the place, outline, colour and type of "
        #expect(HoldToolsText.makeOne("Jug", kept: one, moved: two) == [
            start + "“Jug”, which goes as a hold of its own.", "1 boulder (A) keeps using it.",
            "2 boulders (A, B) of that hold move over.", marked, forGood,
        ])
        #expect(HoldToolsText.makeOne(nil, kept: [], moved: []) == [
            start + "the hold you tapped, which goes as a hold of its own.", "No boulder uses it.", marked, forGood,
        ])
        #expect(HoldToolsText.makeOne(nil, kept: two, moved: one)[2] == "1 boulder (A) of that hold moves over.")
        #expect(HoldToolsText.makeOne(nil, kept: nil, moved: nil)[1...] == [unknown, marked, forGood])
        #expect(HoldToolsText.makeOne(nil, kept: one, moved: nil)[1...] == [unknown, marked, forGood])
    }

    @Test func joiningTwo() {
        let stays = "The hold you picked first stays as it is and stays virtual. The other one goes."
        #expect(HoldToolsText.joinVirtual(two) == [stays, "2 boulders (A, B) move over.", forGood])
        #expect(HoldToolsText.joinVirtual(one)[1] == "1 boulder (A) moves over.")
        #expect(HoldToolsText.joinVirtual([])[1] == "No boulder uses it.")
        #expect(HoldToolsText.joinVirtual(nil)[1] == unknown)
    }
}
