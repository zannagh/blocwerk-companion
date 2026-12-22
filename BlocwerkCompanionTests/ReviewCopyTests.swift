import Testing
@testable import Blocwerk

struct ReviewCopyTests {
    private func item(_ group: ReviewGroup, key: String = "c-1", name: String? = nil, boulders: [String] = []) -> ReviewItem {
        var item = ReviewItem(key: key, group: group, suggested: .keep, answers: [.keep, .remove])
        item.holdName = name
        item.boulders = boulders
        return item
    }

    @Test func questionsNameTheHoldAsTheWebDoes() {
        #expect(ReviewCopy.question(item(.unsure, name: "orange")) == "Is the orange hold the same hold on the new photo?")
        #expect(ReviewCopy.question(item(.notFound)) == "This hold was not found on the new photo. Is it still on the wall?")
        #expect(ReviewCopy.question(item(.handPlaced, name: "red"))
            == "The red hold was placed by hand and now sits on a detection. Merge the two?")
    }

    @Test func aMeasuredMoveSaysWhereItWent() {
        var moved = item(.moved, key: "m-1", name: "blue")
        moved.reason = "38 mm to the left"
        #expect(ReviewCopy.question(moved) == "Did the blue hold move? It was measured at a new spot: 38 mm to the left.")
        #expect(ReviewCopy.whenLeftAlone(moved) == "Left alone, it is the same hold: it stays where it was and no boulder is marked.")
        #expect(ReviewCopy.question(item(.moved, key: "r-1")) == "Did this hold move to this spot?")
    }

    @Test func theSameAnswerReadsPerQuestion() {
        #expect(ReviewCopy.answer(item(.unsure), .keep) == "Same hold")
        #expect(ReviewCopy.answer(item(.replaced), .keep) == "Old hold still there")
        #expect(ReviewCopy.answer(item(.conflicting3D), .keep) == "Add as a hold")
        #expect(ReviewCopy.answer(item(.replaced, boulders: ["A", "B"]), .remove) == "Gone (2 boulders go to the archive)")
        #expect(ReviewCopy.answer(item(.notFound, boulders: ["A"]), .gone) == "Gone (1 boulder goes to the archive)")
        var understood = item(.handPlaced)
        understood.answers = [.keep]
        #expect(ReviewCopy.answer(understood, .keep) == "Understood")
    }

    @Test func aLeftOutDetectionSaysWhyItWasSkipped() {
        var leftOut = item(.leftOut)
        leftOut.reason = "OnMarker"
        leftOut.confidence = 0.934
        leftOut.leavesFinding = true
        #expect(ReviewCopy.skipLine(leftOut) == "Skipped because a marker was or is on this spot · detector confidence 0.93 · may be a missed hold")
        #expect(ReviewCopy.skipLine(item(.newHold)) == nil)
        #expect(ReviewCopy.discardReason("SomethingNew") == "the reason was not recorded")
    }

    @Test func answeringAllAsksFirst() {
        #expect(ReviewCopy.acceptAll(.leftOut, 4) == "All 4: not a hold")
        #expect(ReviewCopy.acceptAllQuestion(.newHold, 1) == "Keep 1 detection as new holds? They go live with Apply.")
    }

    @Test func anAnsweredItemSaysWhoAnswered() {
        var answered = item(.unsure).answered(.keep)
        answered.answeredBy = "Sam"
        #expect(ReviewCopy.answered(answered) == "Same hold · Sam")
        #expect(ReviewCopy.answered(item(.unsure)).isEmpty)
    }
}
