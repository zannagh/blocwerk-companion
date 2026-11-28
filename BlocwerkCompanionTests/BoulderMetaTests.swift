import Foundation
import Testing
@testable import Blocwerk

@MainActor
struct BoulderMetaTests {
    private func entry(_ id: UUID, by creator: UUID? = nil, beta: Bool = false, review: Bool = false) -> BoulderMeta {
        BoulderMeta(boulderId: id, createdByUserId: creator, setterIds: [], hasBetaVideo: beta, needsReview: review, canEdit: true)
    }

    @Test func aFamilyStaysWhenAnyMemberMatches() {
        let reader = UUID()
        let (head, variant) = (UUID(), UUID())
        let filter = BoulderMetaFilter(
            entries: [head: entry(head), variant: entry(variant, by: reader, beta: true)], readerId: reader)
        var mine = BoulderFilter()
        mine.createdByMe = true
        #expect(filter.matches([head, variant], filter: mine) && !filter.matches([head], filter: mine))
        var beta = BoulderFilter()
        beta.hasBetaVideo = true
        #expect(filter.matches([head, variant], filter: beta) && !filter.matches([head], filter: beta))
        var review = BoulderFilter()
        review.needsReview = true
        #expect(!filter.matches([head, variant], filter: review))
        #expect(review.activeCount == 1)
        // Without a reader, nothing is "mine".
        #expect(!BoulderMetaFilter(entries: [variant: entry(variant, by: nil)], readerId: nil).matches([variant], filter: mine))
    }

    @Test func theWallListNarrowsByMeta() async throws {
        let wall = try await FixtureWallDataSource().wall(WallFixtureIDs.wide)
        let families = BoulderFamilies.rows(wall.visibleBoulders)
        let pinky = WallFixtureIDs.pinky
        var filter = BoulderFilter()
        filter.needsReview = true
        let result = BoulderList.apply(
            wall.visibleBoulders, mine: wall.mine, filter: filter, families: families,
            meta: BoulderMetaFilter(entries: [pinky: entry(pinky, review: true)], readerId: nil))
        #expect(result.active.map(\.id) == [pinky])
    }
}
