import Foundation
import Testing
@testable import Blocwerk

@MainActor
struct UsageHeatTests {
    @Test func countsFollowTheWebsRule() async throws {
        let wall = try await FixtureWallDataSource().wall(WallFixtureIDs.variants)
        let counts = WallUsageHeat.counts(wall.visibleBoulders, holds: wall.holds)
        // A draft's holds do not count; every current boulder counts each hold once.
        let current = wall.visibleBoulders.filter { !$0.isDraft && !$0.isArchived && !$0.isHistoric }
        let expected = current.reduce(into: [UUID: Int]()) { result, boulder in
            for hold in Set(boulder.holds.map(\.holdId)) { result[hold, default: 0] += 1 }
        }
        let kickboard = Set((wall.holds?.holds ?? []).filter { $0.onKickboard && !$0.kept }.map(\.id))
        for (hold, count) in expected where !kickboard.contains(hold) {
            #expect(counts[hold] == count)
        }
        let draftOnly = Set(wall.visibleBoulders.filter(\.isDraft).flatMap { $0.holds.map(\.holdId) })
            .subtracting(current.flatMap { $0.holds.map(\.holdId) }).subtracting(kickboard)
        #expect(draftOnly.allSatisfy { counts[$0] == nil })
    }

    @Test func theBusiestHoldPeaksAndTheFieldFallsAway() {
        let field = HeatField.field(holds: [(x: 0.5, y: 0.5, radius: 0.02, count: 4)], max: 4, aspect: 2)
        #expect(field.width == 480 && field.height == 240)
        let centre = field.values[120 * 480 + 240]
        #expect(centre > 0.99 && field.values[0] == 0)
        // A hold used once against a busiest of four is lifted by the gamma: 0.25^0.7.
        let quiet = HeatField.field(holds: [(x: 0.5, y: 0.5, radius: 0.02, count: 1)], max: 4, aspect: 2)
        #expect(abs(quiet.values[120 * 480 + 240] - pow(0.25, 0.7)) < 0.01)
        // A hold off the photo adds nothing and does not trap.
        let outside = HeatField.field(holds: [(x: 3, y: 3, radius: 0.02, count: 4)], max: 4, aspect: 2)
        #expect(outside.values.allSatisfy { $0 == 0 })
    }

    @Test func coloursRunFromBlueToRed() throws {
        let cold = HeatField.colour(0)
        let hot = HeatField.colour(1)
        #expect(cold.0 == 38 && cold.1 == 52 && cold.2 == 160 && cold.3 == 107)
        #expect(hot.0 == 215 && hot.1 == 40 && hot.2 == 35 && hot.3 == 158)
        let image = try #require(HeatField.image(holds: [(x: 0.5, y: 0.5, radius: 0.05, count: 1)], max: 1, aspect: 1))
        #expect(image.width == 480 && image.height == 480)
    }
}
