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

    @Test func onLinkedHoldsATopWinsOverAStartInEitherOrder() async throws {
        let wall = try await FixtureWallDataSource().wall(WallFixtureIDs.variants)
        let holds = try #require(wall.holds?.holds)
        let (first, twin) = (holds[0].id, holds[1].id)
        for kinds in [["Start", "Top"], ["Top", "Start"]] {
            let boulder = BouldersDocumentBoulder(
                id: UUID(), name: "Lap", grade: nil, generation: 0, draft: nil, isHistoric: false, isArchived: false,
                createdAt: Date(), publishedAt: nil, setBy: "Test", noMatch: false, kickboardFootholdsOn: true,
                handsFollowFeet: true, footColorOnly: nil,
                stats: BouldersDocumentStats(ascents: 0, ratingCount: 0, ratingAverage: nil),
                holds: zip([first, twin], kinds).map { BouldersDocumentHold(holdId: $0, type: $1, usage: "HandAndFoot") },
                customRule: nil, styles: nil, parentBoulderId: nil, holdType: nil, holdTypes: nil)
            let data = WallData(
                wall: wall.wall, holds: wall.holds,
                boulders: BouldersDocument(v: 1, wallId: WallFixtureIDs.variants, boulders: [boulder]),
                comments: nil, mine: wall.mine)
            let uses = try #require(HoldUses(data, linkPairs: [[first, twin]], photos: 2))
            #expect(uses.boulders(of: first)?.first?.kind == .top)
            #expect(uses.boulders(of: twin)?.first?.kind == .top)
        }
    }

    @Test func aLineOpensItsBoulderOnlyWhileTheEditorMayBeLeft() {
        let use = HoldUse(name: "B", isHistoric: false, id: UUID())
        #expect(use.opensBoulder(true) && !use.opensBoulder(false))
        #expect(!HoldUse(name: "B", isHistoric: false).opensBoulder(true))
    }
}
