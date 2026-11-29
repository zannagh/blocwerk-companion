import Foundation
import Testing
@testable import Blocwerk

@MainActor
struct HeatTwinsTests {
    @Test func linkedHoldsChainIntoOnePhysicalHold() {
        let (a, b, c, d) = (UUID(), UUID(), UUID(), UUID())
        let twins = HoldTwins(pairs: [[a, b], [b, c]])
        #expect(twins.group(of: a) == [a, b, c] && twins.group(of: c) == [a, b, c])
        #expect(twins.group(of: d) == [d])
    }

    @Test func aBoulderOnOneTwinLightsBothAndCountsOnce() async throws {
        let wall = try await FixtureWallDataSource().wall(WallFixtureIDs.variants)
        let current = try #require(wall.visibleBoulders.first { !$0.isDraft && !$0.isArchived && !$0.isHistoric && !$0.holds.isEmpty })
        let used = try #require(current.holds.first?.holdId)
        let twin = UUID()
        let plain = WallUsageHeat.counts(wall.visibleBoulders, holds: wall.holds)
        let linked = WallUsageHeat.counts(wall.visibleBoulders, holds: wall.holds, pairs: [[used, twin]])
        #expect(plain[twin] == nil)
        #expect(linked[twin] == linked[used] && linked[used] == plain[used])
    }

    @Test func aPlainMemberGetsPairsButNoLinkState() throws {
        let (a, b) = (UUID(), UUID())
        let member = #"{"panelCount":null,"linkCount":null,"linksFinalized":null,"pairs":[["\#(a.uuidString)","\#(b.uuidString)"]]}"#
        let decoded = try JSONDecoder().decode(HoldLinksResponse.self, from: Data(member.utf8))
        #expect(decoded.status == nil && decoded.pairs == [[a, b]])
        let admin = #"{"panelCount":2,"linkCount":5,"linksFinalized":false}"#
        let older = try JSONDecoder().decode(HoldLinksResponse.self, from: Data(admin.utf8))
        #expect(older.status != nil && older.pairs == nil)
    }
}
