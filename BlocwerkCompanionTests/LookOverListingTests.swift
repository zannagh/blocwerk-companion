import Foundation
import Testing
@testable import Blocwerk

struct LookOverListingTests {
    private typealias Make = LookOverFindingMaking

    private func listing(_ findings: [LookOverFinding]) -> LookOverListing {
        var listing = LookOverListing()
        listing.take(findings)
        return listing
    }

    /// The pills of each view add up to its chip, and "All findings" to what Finish names.
    private func expectCountsToAddUp(_ listing: LookOverListing, _ findings: [LookOverFinding]) {
        for scope in [LookOverScope.onBoulders, .all] {
            let pills = listing.sections(scope).compactMap(\.pill).compactMap { Int($0.split(separator: " ")[0]) }
            #expect(pills.reduce(0, +) == listing.openCount(scope))
        }
        #expect(listing.openCount(.all) == findings.count(where: \.countsAsOpen))
    }

    @Test func theCountsAddUpBeforeAndAfterAnswers() {
        var findings = Make.fullSet()
        var list = listing(findings)
        expectCountsToAddUp(list, findings)
        #expect(list.openCount(.all) == findings.count - 3)
        #expect(list.openCount(.onBoulders) == 5)
        for at in [3, 6, 7, 14] {
            findings[at] = Make.answered(findings[at])
            list.take(findings)
            expectCountsToAddUp(list, findings)
        }
    }

    @Test func aDetectionOnAMarkerDoesNotCount() {
        var marker = Make.finding(.discardedDetection, confidence: 0.99)
        marker.details.discardReason = "OnMarkerInNewPhoto"
        #expect(!marker.isLikelyMissed && !marker.countsAsOpen)
        #expect(listing([marker]).sections(.all).first?.pill == nil)
        #expect(listing([marker]).sections(.all).first?.sub == "1 more was left out, probably no hold")
    }

    @Test func anAnsweredLineKeepsItsPlaceAndItsView() {
        var findings = [Make.finding(.unsureMatch, boulders: 1), Make.finding(.unsureMatch, boulders: 1)]
        var list = listing(findings)
        findings[0] = Make.answered(findings[0])
        // Its answer took the boulder off the hold, and the server sorts it to the end.
        findings[0] = LookOverFinding(id: findings[0].id, kind: .unsureMatch, status: 1)
        let added = Make.finding(.unsureMatch)
        list.take([findings[1], added, findings[0]])
        #expect(list.sections(.all).first?.findings.map(\.id) == [findings[0].id, findings[1].id, added.id])
        #expect(list.sections(.onBoulders).first?.findings.map(\.id) == [findings[0].id, findings[1].id])
    }

    @Test func aHoldNoBoulderUsesIsOnlyUnderAllFindings() {
        let used = Make.finding(.notFound, boulders: 1, holdKept: true)
        let unused = Make.finding(.sameSpot, holdKept: true, covered: true, other: UUID())
        let list = listing([used, unused])
        #expect(list.sections(.onBoulders).flatMap(\.findings).map(\.id) == [used.id])
        #expect(list.sections(.all).flatMap(\.findings).map(\.id) == [used.id, unused.id])
    }

    @Test func everyGroupActionIsInTheListUnderAllFindings() {
        let findings = Make.fullSet()
        let expected = LookOverGroups.actions(findings)
        #expect(Set(expected.map(\.kind)) == [.settle, .keepUnchanged, .removeUnused, .addDetections])
        #expect(expected.count == 10)
        let listed = listing(findings).sections(.all).flatMap(\.actions)
        #expect(listed.count == expected.count)
        for action in expected {
            let found = listed.first { $0.label == action.label }
            #expect(found?.question == action.question)
            #expect(found?.kind == action.request.findingIds.first.map { _ in action.kind })
            #expect(Set(found?.request.findingIds ?? []) == Set(action.request.findingIds))
            #expect(found?.request.kind == action.request.kind)
            #expect(found?.request.onlyCovered == action.request.onlyCovered)
            #expect(found?.request.onlyWithoutBoulders == action.request.onlyWithoutBoulders)
        }
    }

    @Test func aButtonCountsDownAndStaysUntilNoneIsOpen() {
        var findings = [Make.finding(.unsureMatch, boulders: 1), Make.finding(.unsureMatch, boulders: 1)]
        var list = listing(findings)
        #expect(list.sections(.onBoulders).first?.actions.map(\.label) == ["Mark the 2 unsure matches on boulders as same hold"])
        findings[0] = Make.answered(findings[0])
        list.take(findings)
        #expect(list.sections(.onBoulders).first?.actions.map(\.label) == ["Mark the 1 unsure match on boulders as same hold"])
        #expect(list.sections(.all).first?.actions.map(\.label) == ["Mark the 1 unsure match as same hold"])
        #expect(list.sections(.all).first?.actions.first?.request.findingIds == [findings[1].id])
        findings[1] = Make.answered(findings[1])
        list.take(findings)
        #expect(list.sections(.onBoulders).first?.actions.isEmpty == true)
        #expect(list.sections(.all).first?.actions.isEmpty == true)
        #expect(list.sections(.all).first?.pill == "all answered")
    }

    @Test func theMissingAndDiscardedButtonsStayForTheLastOne() {
        let newHold = UUID()
        var findings = (0..<3).map { _ in Make.finding(.sameSpot, holdKept: true, covered: true, other: newHold) }
            + (0..<2).map { _ in Make.finding(.notFound, holdKept: true, looksUnchanged: true) }
            + (0..<2).map { _ in Make.finding(.discardedDetection, confidence: 0.95) }
        var list = listing(findings)
        for at in [0, 1, 3, 5] {
            findings[at] = Make.answered(findings[at])
        }
        list.take(findings)
        #expect(list.sections(.all).flatMap(\.actions).map(\.label) == [
            "Not there any more: the 1 hold under a new hold that no boulder uses",
            "Keep 1 hold",
            "Keep the 1 old hold",
            "Remove the 1 old hold",
            "Add the 1 with confidence ≥ 0.9 that overlaps no hold",
        ])
    }

    @Test func aSectionsSubLineSaysHowManyThereAre() {
        let findings = [Make.finding(.unsureMatch, boulders: 1), Make.finding(.unsureMatch)]
        let list = listing(findings)
        #expect(list.sections(.onBoulders).first?.sub == "1 on boulders · 2 in all, 2 open")
        #expect(list.sections(.all).first?.sub == "1 on boulders · 2 in all")
        #expect(!listing([Make.finding(.unsureMatch)]).hasBoulders)
    }
}
