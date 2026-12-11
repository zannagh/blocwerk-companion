import Testing
@testable import Blocwerk

struct PendingReviewAnswersTests {
    private func item(_ key: String, _ answer: ReviewAnswer) -> ReviewAnswerItem {
        ReviewAnswerItem(key: key, answer: answer)
    }

    @Test func answersGoOutInOrderAsOneBatch() {
        var pending = PendingReviewAnswers()
        pending.add(item("a", .keep))
        pending.add(item("b", .gone))
        #expect(pending.isWaiting("a"))
        #expect(pending.takeBatch() == [item("a", .keep), item("b", .gone)])
        #expect(pending.isIdle)
    }

    @Test func aFailedBatchKeepsTheLatestAnswerPerItemForRetry() {
        var pending = PendingReviewAnswers()
        pending.failed([item("a", .keep), item("b", .gone), item("a", .notSame)])
        #expect(pending.unsaved == [item("a", .notSame), item("b", .gone)])
        #expect(pending.takeUnsaved() == [item("a", .notSame), item("b", .gone)])
        #expect(pending.isIdle)
    }

    @Test func anItemAnsweredAgainMeanwhileIsNotKeptFromTheFailedBatch() {
        var pending = PendingReviewAnswers()
        let batch = [item("a", .keep), item("b", .gone)]
        pending.add(item("a", .undo))
        pending.failed(batch)
        #expect(pending.unsaved == [item("b", .gone)])
        #expect(pending.waiting == [item("a", .undo)])
    }

    @Test func aNewAnswerReplacesAnUnsavedOne() {
        var pending = PendingReviewAnswers()
        pending.failed([item("a", .keep)])
        pending.add(item("a", .remove))
        #expect(pending.unsaved.isEmpty)
        #expect(pending.waiting == [item("a", .remove)])
    }
}
