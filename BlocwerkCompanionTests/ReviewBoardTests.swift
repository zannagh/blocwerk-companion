import Foundation
import Testing
@testable import Blocwerk

struct ReviewBoardTests {
    private func board() throws -> ReviewBoard {
        ReviewBoard(try #require(UpdateReviewFixture.review()))
    }

    @Test func itStartsOnTheFirstGroupWithSomethingToCheck() throws {
        let board = try board()
        #expect(board.group == .unsure)
        #expect(board.queue.map(\.key) == ["c-3e4f5a6b-7c8d-4e9f-8a0b-1c2d3e4f5a6b"])
    }

    @Test func anAnswerShowsAtOnceAndCountsByTheServersRule() throws {
        var board = try board()
        board.record("c-3e4f5a6b-7c8d-4e9f-8a0b-1c2d3e4f5a6b", .keep)
        #expect(board.queue.isEmpty)
        #expect(board.counts.toCheck == 3)
        #expect(board.counts.open == 2)
        // "Not the same hold" is answered, but stays open for the look-over.
        board.record("c-3e4f5a6b-7c8d-4e9f-8a0b-1c2d3e4f5a6b", .notSame)
        #expect(board.counts.toCheck == 3)
        #expect(board.counts.open == 3)
    }

    @Test func undoPutsAServerAnswerBackToUnanswered() throws {
        var board = try board()
        let key = "n-bbbbbbbb-0000-4000-8000-000000000004"
        board.record(key, .undo)
        #expect(board.item(key)?.answer == nil)
        #expect(board.counts.answered == 0)
    }

    @Test func aPanelShowsOnlyItsItemsAndItsGroups() throws {
        var board = try board()
        board.show(panel: UpdateReviewFixture.left)
        #expect(board.groups.map(\.group) == [.leftOut, .newHold])
        #expect(board.group == .leftOut)
        #expect(board.toCheck(on: UpdateReviewFixture.left) == 1)
        #expect(board.toCheck(on: UpdateReviewFixture.centre) == 3)
    }

    @Test func settlingKeepsAnAnswerGivenAgainMeanwhile() throws {
        var board = try board()
        let first = "c-3e4f5a6b-7c8d-4e9f-8a0b-1c2d3e4f5a6b"
        let second = "k-aaaaaaaa-0000-4000-8000-000000000002"
        board.record(first, .keep)
        board.record(second, .gone)
        // The server's read does not have them yet; `second` was answered again after the batch went out.
        board.settle(nil, keys: [first, second]) { $0 == second }
        #expect(board.item(first)?.answer == nil)
        #expect(board.item(second)?.answer == .gone)
    }

    @Test func aNewReadReplacesTheLocalAnswers() throws {
        var board = try board()
        board.record("c-3e4f5a6b-7c8d-4e9f-8a0b-1c2d3e4f5a6b", .keep)
        var after = try #require(UpdateReviewFixture.review())
        after.items[0] = after.items[0].answered(.notSame)
        board.replace(after)
        #expect(board.item("c-3e4f5a6b-7c8d-4e9f-8a0b-1c2d3e4f5a6b")?.answer == .notSame)
    }

    @Test func aGroupWithNothingLeftOnThePanelGivesWay() throws {
        var board = try board()
        board.group = .moved
        board.show(panel: UpdateReviewFixture.left)
        #expect(board.group == .leftOut)
    }
}
