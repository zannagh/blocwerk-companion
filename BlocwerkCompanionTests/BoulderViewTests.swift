import Foundation
import Testing
@testable import Blocwerk

@MainActor
struct BoulderViewTests {
    @Test func loadsTheMultiPanelBoulder() async throws {
        let model = BoulderViewModel(wallId: WallFixtureIDs.wide, boulderId: WallFixtureIDs.pinky)
        await model.load(from: FixtureWallDataSource())
        #expect(model.state == .loaded)
        let holds = try #require(model.holds)
        #expect(holds.roles.count == 6)
        #expect(holds.panels.count == 2)
        #expect(holds.missing == 0)
        #expect(holds.roles.values.filter { $0.kind == .start }.count == 1)
        #expect(holds.roles.values.filter { $0.kind == .top }.count == 1)
        #expect(model.start?.col == 0)
        #expect(model.comments.isEmpty)
        #expect(model.data?.mine.tick(for: WallFixtureIDs.pinky)?.attempts == 1)
    }

    @Test func listsCommentsNewestFirst() async throws {
        let social = try await FixtureWallDataSource().wall(WallFixtureIDs.social)
        let boulder = try #require(social.visibleBoulders.first { $0.name == "Social boulder" })
        let model = BoulderViewModel(wallId: WallFixtureIDs.social, boulderId: boulder.id)
        model.show(social)
        #expect(model.comments.count == 2)
        #expect(zip(model.comments, model.comments.dropFirst()).allSatisfy { $0.createdAt >= $1.createdAt })
    }

    @Test func showsTheFamilyWithTheParentFirst() async throws {
        let wall = try await FixtureWallDataSource().wall(WallFixtureIDs.variants)
        let variant = try #require(wall.visibleBoulders.first { $0.parentBoulderId != nil && !$0.isDraft })
        let model = BoulderViewModel(wallId: WallFixtureIDs.variants, boulderId: variant.id)
        model.show(wall)
        #expect(model.family.first?.id == variant.parentBoulderId)
        #expect(!model.family.contains { $0.id == variant.id || $0.isDraft })
    }

    @Test func unknownBoulderFails() async throws {
        let model = BoulderViewModel(wallId: WallFixtureIDs.wide, boulderId: UUID())
        model.show(try await FixtureWallDataSource().wall(WallFixtureIDs.wide))
        if case .failed = model.state {
        } else {
            Issue.record("expected a failure")
        }
    }

    @Test func missingHoldsAreCounted() throws {
        let boulder = BouldersDocumentBoulder(
            id: UUID(), name: "Old", grade: nil, generation: 0, draft: nil, isHistoric: true, isArchived: false,
            createdAt: .now, publishedAt: nil, setBy: "Test", noMatch: false, kickboardFootholdsOn: true,
            handsFollowFeet: true, footColorOnly: "yellow",
            stats: BouldersDocumentStats(ascents: 0, ratingCount: 0, ratingAverage: nil),
            holds: [BouldersDocumentHold(holdId: UUID(), type: "start", usage: "footonly")],
            customRule: nil, styles: nil, parentBoulderId: nil, holdType: nil, holdTypes: nil)
        let wall = WallDocument(v: 1, wallId: UUID(), name: "W", description: nil, angle: 0, generation: 0, photoSha: nil, panels: [])
        let holds = HoldsDocument(v: 1, wallId: wall.wallId, generation: 0, holds: [])
        let summary = BoulderHolds(boulder: boulder, holds: holds, grid: WallPanelGrid(wall: wall, holds: holds))
        #expect(summary.missing == 1)
        #expect(!summary.colourRuleMatches)
        #expect(summary.roles.values.first == HoldRole(kind: .start, usage: .footOnly))
    }

    @Test(arguments: [(30.0, "just now"), (300, "5m ago"), (7_200, "2h ago"), (100_000, "yesterday"), (300_000, "3d ago")])
    func relativeTimes(seconds: Double, text: String) {
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        #expect(RelativeTime.text(now.addingTimeInterval(-seconds), now: now) == text)
    }
}
