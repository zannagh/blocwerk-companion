import Foundation
import Testing
@testable import Blocwerk

struct LookOverDeckTests {
    static let findingJSON = #"""
    {"id":"6b1b0c2e-3333-4a6f-9c11-000000000009","kind":5,"status":0,"answer":null,"generation":7,
     "oldHoldId":"aaaaaaaa-0000-4000-8000-000000000001","holdId":"aaaaaaaa-0000-4000-8000-000000000002",
     "otherHoldId":"aaaaaaaa-0000-4000-8000-000000000003","holdName":"orange","hasOld":true,"hasModel":false,
     "photoScore":0.2,"confidence":null,"converted":false,
     "boulders":[{"id":"bbbbbbbb-0000-4000-8000-000000000001","name":"Sunrise","needsReview":true}],
     "answers":[0,2,3,4],"answeredBy":null,"clearedBoulders":0,"canUndo":false,"holdKept":false,"keptAtUpdate":false}
    """#

    private func finding(_ kind: LookOverKind, answers: [LookOverAnswerKind], boulders: Int = 0, status: Int = 0) -> LookOverFinding {
        var finding = LookOverFinding(kind: kind, status: status, boulders: (0..<boulders).map { LookOverFindingBoulder(id: UUID(), name: "B\($0)") })
        finding.details.answers = answers
        finding.details.holdId = UUID()
        return finding
    }

    @Test func aFindingReadsItsAnswersByNumberAndItsBouldersByName() throws {
        let finding = try DocumentDecoder.decode(LookOverFinding.self, from: Data(Self.findingJSON.utf8))
        #expect(finding.kind == .replacedByOther)
        #expect(finding.details.answers == [.settle, .removeHold, .useNewHold, .reassign])
        #expect(finding.details.holdName == "orange")
        #expect(finding.details.hasOld)
        #expect(finding.boulders.map(\.name) == ["Sunrise"])
        #expect(LookOverDeck.buttons(finding) == [.settle, .useNewHold, .removeHold])
        #expect(LookOverDeck.needsPhoto(finding))
        #expect(LookOverDeck.pictures(finding).map(\.view) == [.old, .new])
    }

    @Test func anAnswerIsSentByNameWithTheBouldersAsRead() throws {
        let id = UUID()
        let body = LookOverAnswerBody(answer: .useNewHold, expectedBoulderIds: [id])
        let text = try #require(String(data: JSONEncoder().encode(body), encoding: .utf8))
        #expect(text.contains(#""answer":"UseNewHold""#))
        #expect(text.contains(id.uuidString))
        let named = try JSONDecoder().decode([LookOverAnswerKind].self, from: Data(#"["Settle", 7, "Unknown", 42]"#.utf8))
        #expect(named == [.settle, .unlink, .other, .other])
    }

    @Test func openFindingsUsedByBouldersComeFirstAndChipsCount() {
        let unused = finding(.unsureMatch, answers: [.settle, .differentHold])
        let used = finding(.sameSpot, answers: [.settle, .removeHold], boulders: 2)
        let answered = finding(.unsureMatch, answers: [.settle], status: 1)
        var deck = LookOverDeck(findings: [unused, used, answered])
        #expect(deck.open.map(\.id) == [used.id, unused.id])
        #expect(deck.chips.map(\.title) == ["Same spot", "Unsure matches"])
        deck.chip = "Unsure matches"
        #expect(deck.queue.map(\.id) == [unused.id])
    }

    @Test func allShowsWhatCountsAsOpenAndWhatWasLeftOutHasItsOwnChip() {
        let match = finding(.unsureMatch, answers: [.settle])
        let missed = LookOverFinding(kind: .discardedDetection, confidence: 0.95)
        let covered = LookOverFinding(kind: .discardedDetection, confidence: 0.95, overlap: 0.8)
        let unsure = LookOverFinding(kind: .discardedDetection, confidence: 0.5)
        var deck = LookOverDeck(findings: [covered, match, unsure, missed])
        #expect(deck.queue.map(\.id) == [match.id, missed.id])
        #expect(deck.countedOpen == 2)
        #expect(deck.chips.map(\.title) == ["Unsure matches", "Discarded detections", "Probably no holds"])
        #expect(deck.chips.map(\.count) == [1, 1, 2])
        deck.chip = "Probably no holds"
        #expect(deck.queue.map(\.id) == [covered.id, unsure.id])
        #expect(LookOverDeck(findings: [covered]).showsChips)
        #expect(!LookOverDeck(findings: [match]).showsChips)
    }

    @Test func theCardsWordsAreTheWebs() {
        let sameSpot = finding(.sameSpot, answers: [.settle, .removeHold], boulders: 1)
        #expect(LookOverCardCopy.button(sameSpot, .settle) == "Both are there")
        #expect(LookOverCardCopy.button(sameSpot, .removeHold) == "Old hold is gone")
        #expect(LookOverCardCopy.question(sameSpot, .removeHold).hasPrefix("Remove this hold from the wall? 1 boulder uses it (B0)."))
        #expect(LookOverCardCopy.button(finding(.unsureLink, answers: [.unlink]), .unlink) == "No, two holds")
        var gone = finding(.notFound, answers: [], status: 3)
        gone.details.closedReason = 0
        #expect(LookOverCardCopy.answered(gone) == "Hold removed in the hold editor")
        #expect(LookOverCardCopy.finishLabel(open: 3) == "Finish anyway — 3 open")
        #expect(LookOverAnswerKind.removeHold.asksFirst && !LookOverAnswerKind.settle.asksFirst)
    }

    @Test func aFindingWhoseHoldIsGoneSaysThereIsNothingToDecide() {
        var gone = finding(.unsureMatch, answers: [.settle])
        gone.details.holdId = nil
        #expect(LookOverCardCopy.settleLabel(gone) == "Understood")
        #expect(LookOverCardCopy.detail(gone) == "This hold is no longer on the wall as the update left it. Nothing is left to decide.")
    }
}
