import Foundation
import Testing
@testable import Blocwerk

struct UpdateReviewDecodingTests {
    @Test func theServersReviewReadsWithEveryField() throws {
        let review = try #require(UpdateReviewFixture.review())
        #expect(review.refreshId == UpdateReviewFixture.runId)
        #expect(review.decisionsVersion == "v-41")
        #expect(review.panels.map(\.name) == ["Centre panel", "Left panel"])
        #expect(review.items.map(\.group) == [.unsure, .notFound, .leftOut, .newHold, .moved])
        let unsure = review.items[0]
        #expect(unsure.answers == [.keep, .notSame])
        #expect(unsure.suggested == .keep)
        #expect(unsure.boulders == ["Sunrise", "Crimp City"])
        #expect(unsure.holdName == "orange")
        #expect(unsure.x == 0.42)
        #expect(review.items[3].answer == .keepNew)
        #expect(review.items[3].answeredBy == "Sam")
        #expect(review.items[2].reason == "SeenOnNeighbourPanel")
    }

    @Test func theCountsWorkedOutHereAreTheServers() throws {
        let review = try #require(UpdateReviewFixture.review())
        #expect(ReviewCounts.of(review.items) == review.counts)
    }

    @Test func anUnknownGroupOrAnswerStillReadsAndIsNeverSent() throws {
        let json = #"{"key":"x-1","group":"somethingNew","answers":["keep","pinch"],"suggested":"pinch","answer":null}"#
        let item = try DocumentDecoder.decode(ReviewItem.self, from: Data(json.utf8))
        #expect(item.group == .other)
        #expect(item.answers == [.keep, .other("pinch")])
        #expect(item.buttons == [.keep])
        #expect(item.boulders.isEmpty)
        #expect(!item.leavesFinding)
    }

    @Test func pascalCaseNamesReadTheSame() throws {
        let json = #"{"key":"k-1","group":"NotFound","answers":["StillThere","Gone"],"suggested":"StillThere"}"#
        let item = try DocumentDecoder.decode(ReviewItem.self, from: Data(json.utf8))
        #expect(item.group == .notFound)
        #expect(item.answers == [.stillThere, .gone])
    }

    @Test func answersAreSentCamelCaseAndRoundTrip() throws {
        let body = ReviewAnswersBody(answers: [ReviewAnswerItem(key: "k-1", answer: .stillThere), ReviewAnswerItem(key: "d-2", answer: .undo)])
        let data = try JSONEncoder().encode(body)
        let text = try #require(String(data: data, encoding: .utf8))
        #expect(text.contains(#""answer":"stillThere""#))
        #expect(text.contains(#""answer":"undo""#))
        let back = try JSONDecoder().decode([String: [ReviewAnswerItem]].self, from: data)
        #expect(back["answers"] == body.answers)
    }

    @Test func everyKnownAnswerRoundTripsByName() throws {
        let all: [ReviewAnswer] = [.undo, .keep, .remove, .notSame, .stillThere, .gone, .keepNew, .notAHold, .leaveOut, .addAsHold, .moved, .sameHold, .dismiss]
        for answer in all {
            #expect(ReviewAnswer(name: answer.name) == answer)
            #expect(answer.isSendable)
        }
    }

    @Test func acceptNamesTheGroupAndAnOptionalPanel() throws {
        let all = try #require(String(data: JSONEncoder().encode(ReviewAcceptBody(group: .leftOut, panelId: nil)), encoding: .utf8))
        #expect(all.contains(#""group":"leftOut""#))
        #expect(all.contains(#""panelId":null"#))
    }

    @Test func theSummaryReadsItsNumbersAndMovedHolds() throws {
        let read = try DocumentDecoder.decode(RefreshSummaryRead.self, from: Data(UpdateReviewFixture.summaryJSON.utf8))
        #expect(read.canApply)
        #expect(read.status == 4)
        #expect(read.decisionsVersion == "v-41")
        let summary = try #require(read.summary)
        #expect((summary.refound, summary.newHolds, summary.keptInPlace, summary.replacedHolds, summary.bouldersChanging) == (112, 9, 3, 1, 2))
        #expect(summary.movedHolds == [MovedHoldLine(holdName: "green", text: "moved 42 mm", boulders: ["Sunrise"])])
        #expect(summary.fullRevision == nil)
    }

    @Test func aSummaryWithoutOptionalPartsStillReads() throws {
        let json = #"{"refreshId":"0b7a3c1e-2d4f-4a6b-8c9d-0e1f2a3b4c5d","status":3,"summary":{"fullRevision":{"holdsCreated":80,"oldHoldsRetired":75,"bouldersArchived":["A"]}}}"#
        let read = try DocumentDecoder.decode(RefreshSummaryRead.self, from: Data(json.utf8))
        #expect(!read.canApply)
        #expect(read.summary?.fullRevision == RefreshFullRevision(holdsCreated: 80, oldHoldsRetired: 75, bouldersArchived: ["A"]))
        #expect(read.summary?.refound == 0)
    }
}
