import Foundation
import Testing
@testable import Blocwerk

struct LookOverAnswerWordsTests {
    private func finding(_ kind: LookOverKind, _ answers: [LookOverAnswerKind], holdKept: Bool = false) -> LookOverFinding {
        var finding = LookOverFindingMaking.finding(kind, boulders: 1, holdKept: holdKept)
        finding.details.answers = answers
        return finding
    }

    @Test func theLineUnderTheAnswersNamesTheFinalOnes() {
        let unsure = finding(.unsureMatch, [.settle, .differentHold])
        #expect(LookOverCardCopy.finalNote(unsure, isPending: true) == "“Different hold” cannot be undone here.")
        #expect(LookOverCardCopy.finalNote(unsure, isPending: false) == "“Same hold” and “Different hold” cannot be undone here.")
        let moved = finding(.suspectedMove, [.settle, .confirmMove])
        #expect(LookOverCardCopy.finalNote(moved, isPending: true) == "“It moved” cannot be undone here.")
        let replaced = finding(.replacedByOther, [.settle, .useNewHold, .removeHold])
        #expect(LookOverCardCopy.finalNote(replaced, isPending: true) == "“Old hold is gone” cannot be undone here. "
            + "A wall admin can undo “Boulders should use the new hold” under Wall settings, Possible duplicate holds.")
        let linked = finding(.unsureLink, [.settle, .unlink])
        #expect(LookOverCardCopy.finalNote(linked, isPending: true) == "“No, two holds” cannot be undone here.")
        // A discarded detection's answers are both taken back, waiting or not.
        let discarded = finding(.discardedDetection, [.settle, .addHold])
        #expect(LookOverCardCopy.finalNote(discarded, isPending: false) == nil)
        #expect(LookOverCardCopy.finalNote(finding(.matchedToHandPlaced, [.settle]), isPending: true) == nil)
        for answer in [LookOverAnswerKind.confirmMove, .differentHold, .removeHold] {
            #expect(LookOverCardCopy.question(unsure, answer).hasSuffix(" This cannot be undone here."))
        }
    }

    @Test func aHoldTheUpdateCouldNotFindIsStillInItsOldPlace() {
        let missing = finding(.notFound, [.settle, .removeHold], holdKept: true)
        #expect(LookOverCardCopy.button(missing, .settle) == "Still in its old place")
        #expect(LookOverCardCopy.button(missing, .removeHold) == "Not there any more")
        #expect(LookOverCardCopy.answered(LookOverFindingMaking.answered(missing)) == "Still in its old place")
    }

    private func body(_ newHold: [UUID]?) throws -> [String: Any] {
        let body = LookOverAnswerBody(answer: .useNewHold, expectedBoulderIds: [UUID(), UUID()], newHoldBoulderIds: newHold)
        return try #require(try JSONSerialization.jsonObject(with: JSONEncoder().encode(body)) as? [String: Any])
    }

    @Test func theBodyNamesTheBouldersOnlyWhenNotAllMove() throws {
        #expect(try body(nil)["newHoldBoulderIds"] == nil)
        let one = UUID()
        #expect(try body([one])["newHoldBoulderIds"] as? [String] == [one.uuidString])
        #expect(try body([])["newHoldBoulderIds"] as? [String] == [])
    }

    @Test func theSheetsWordsFollowTheChoices() {
        let replaced = LookOverFindingMaking.finding(.replacedByOther, boulders: 3)
        #expect(LookOverCardCopy.newHoldConfirm(boulders: 3, declined: 0) == "Merge into the new hold")
        #expect(LookOverCardCopy.newHoldConfirm(boulders: 3, declined: 1) == "Move 2, retire 1")
        #expect(LookOverCardCopy.newHoldConfirm(boulders: 3, declined: 3) == "Remove the old hold")
        #expect(LookOverCardCopy.newHoldQuestion(replaced, declined: 1).hasSuffix("under Wall settings, Possible duplicate holds."))
        #expect(LookOverCardCopy.newHoldQuestion(replaced, declined: 3).hasSuffix("This cannot be undone here."))
        #expect(LookOverCardCopy.retiredLine([]) == nil)
        #expect(LookOverCardCopy.retiredLine(["Old Friend"]) == "Old Friend becomes historic, because its hold is gone.")
        #expect(LookOverCardCopy.retiredLine(["A", "B"]) == "A and B become historic, because their hold is gone.")
    }
}
