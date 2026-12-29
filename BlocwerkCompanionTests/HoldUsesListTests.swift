import Foundation
import Testing
@testable import Blocwerk

/// What the card's boulder list knows of each boulder.
struct HoldUsesListTests {
    @Test func aBoulderCarriesItsGradeDraftAndWhatTheHoldIsInIt() async throws {
        let wall = try await FixtureWallDataSource().wall(WallFixtureIDs.variants)
        let holds = try #require(wall.holds?.holds)
        let (first, twin) = (holds[0].id, holds[1].id)
        let id = UUID()
        let boulder = BouldersDocumentBoulder(
            id: id, name: "Lap", grade: "5", generation: 0, draft: true, isHistoric: false, isArchived: false,
            createdAt: Date(), publishedAt: nil, setBy: "Test", noMatch: false, kickboardFootholdsOn: true,
            handsFollowFeet: true, footColorOnly: nil,
            stats: BouldersDocumentStats(ascents: 0, ratingCount: 0, ratingAverage: nil),
            holds: [
                BouldersDocumentHold(holdId: first, type: "Normal", usage: "HandAndFoot"),
                BouldersDocumentHold(holdId: twin, type: "Start", usage: "HandAndFoot"),
            ],
            customRule: nil, styles: nil, parentBoulderId: nil, holdType: nil, holdTypes: nil, lapGrades: ["6B"])
        let data = WallData(
            wall: wall.wall, holds: wall.holds,
            boulders: BouldersDocument(v: 1, wallId: WallFixtureIDs.variants, boulders: [boulder]),
            comments: nil, mine: wall.mine)

        let linked = try #require(HoldUses(data, linkPairs: [[first, twin]], photos: 2))
        let use = try #require(linked.boulders(of: first)?.first)
        #expect(linked.boulders(of: first)?.count == 1)
        #expect(use.id == id && use.isDraft && !use.isHistoric)
        #expect(use.grade == LapGrades.label("5", lapGrades: ["6B"]))
        // A start on the linked copy is a start on this one; the copy alone is a plain hold.
        #expect(use.kind == .start)
        #expect(linked.boulders(ofCopy: first)?.first?.kind == .normal)
        #expect(linked.boulders(ofCopy: twin)?.first?.kind == .start)
    }
}
