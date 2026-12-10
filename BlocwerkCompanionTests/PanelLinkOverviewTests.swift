import Foundation
import Testing
@testable import Blocwerk

/// The link tool's rules, as the web's PanelLinkOverview: states, marks, doubles, the numbered list and the first pair.
struct PanelLinkOverviewTests {
    private let l1 = UUID(uuidString: "7B000000-0000-4000-8000-000000000001")!
    private let l2 = UUID(uuidString: "7B000000-0000-4000-8000-000000000002")!
    private let r1 = UUID(uuidString: "7B000000-0000-4000-8000-000000000011")!
    private let r2 = UUID(uuidString: "7B000000-0000-4000-8000-000000000012")!
    private let far = UUID(uuidString: "7B000000-0000-4000-8000-000000000021")!

    @Test func aHoldLinkedToTwoHoldsOfTheOtherPhotoIsADouble() {
        let links = [HoldLinkPair(a: l1, b: r1), HoldLinkPair(a: r2, b: l1), HoldLinkPair(a: l2, b: far)]
        let doubles = PanelLinkOverview.doubles(left: [l1, l2], right: [r1, r2], links: links)
        #expect(doubles == [l1])
        #expect(PanelLinkOverview.state(l1, links: links, doubles: doubles) == .double)
        #expect(PanelLinkOverview.state(r1, links: links, doubles: doubles) == .linked)
        #expect(PanelLinkOverview.state(l2, links: links, doubles: doubles) == .linked)
        #expect(PanelLinkOverview.state(UUID(), links: links, doubles: doubles) == .unlinked)
    }

    @Test func theMarkCountsLinksToTheOtherPhotoOrPointsElsewhere() {
        let links = [HoldLinkPair(a: l1, b: r1), HoldLinkPair(a: l1, b: r2), HoldLinkPair(a: l2, b: far)]
        let right: Set = [r1, r2]
        #expect(PanelLinkOverview.mark(l1, other: right, links: links) == "2")
        #expect(PanelLinkOverview.mark(l2, other: right, links: links) == PanelLinkOverview.linkedElsewhereMark)
        #expect(PanelLinkOverview.mark(UUID(), other: right, links: links) == nil)
    }

    @Test func theListKeepsOnlyLinksAcrossTheTwoPhotosInTheWallsOrder() {
        let links = [HoldLinkPair(a: l2, b: far), HoldLinkPair(a: r2, b: l2), HoldLinkPair(a: l1, b: r1), HoldLinkPair(a: l1, b: l2)]
        let between = PanelLinkOverview.between(left: [l1, l2], right: [r1, r2], links: links)
        #expect(between == [HoldLinkPair(a: r2, b: l2), HoldLinkPair(a: l1, b: r1)])
    }

    @Test func theToolOpensOnTheFirstPanelAndANeighbour() throws {
        let panel = { (col: Int, row: Int) in WallPanel(id: UUID(), col: col, row: row, sha: nil, isOutdated: false) }
        let first = panel(0, 0)
        let apart = panel(2, 0)
        let below = panel(0, 1)
        let pair = try #require(PanelLinkOverview.initialPair([first, apart, below]))
        #expect(pair.left == first && pair.right == below)
        let none = try #require(PanelLinkOverview.initialPair([first, apart]))
        #expect(none.right == apart)
        #expect(PanelLinkOverview.initialPair([first]) == nil)
    }

    @Test func pairsReadTheAnswerAndJoinEitherWay() {
        let pairs = HoldLinkPair.from([[l1, r1], [l2], []])
        #expect(pairs == [HoldLinkPair(a: l1, b: r1)])
        #expect(pairs[0].joins(r1, l1) && pairs[0].partner(of: r1) == l1 && pairs[0].partner(of: l2) == nil)
    }
}
