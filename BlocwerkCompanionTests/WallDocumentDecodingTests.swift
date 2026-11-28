import Foundation
import Testing
@testable import Blocwerk

struct WallDocumentDecodingTests {
    private static var fixtureURLs: [URL] {
        let urls = Bundle.main.urls(forResourcesWithExtension: "json", subdirectory: nil) ?? []
        return urls.filter { $0.lastPathComponent.hasPrefix("bwfx-") }
    }

    @Test func everyCapturedDocumentDecodes() throws {
        let urls = Self.fixtureURLs
        #expect(urls.count > 40)
        for url in urls {
            let name = url.lastPathComponent
            let data = try Data(contentsOf: url)
            switch name {
            case _ where name.hasPrefix("bwfx-wall-"): _ = try DocumentDecoder.decode(WallDocument.self, from: data)
            case _ where name.hasPrefix("bwfx-holds-"): _ = try DocumentDecoder.decode(HoldsDocument.self, from: data)
            case _ where name.hasPrefix("bwfx-boulders-"): _ = try DocumentDecoder.decode(BouldersDocument.self, from: data)
            case _ where name.hasPrefix("bwfx-comments-"): _ = try DocumentDecoder.decode(CommentsDocument.self, from: data)
            case _ where name.hasPrefix("bwfx-docs-"): _ = try DocumentDecoder.decode(DataDocumentIndex.self, from: data)
            case _ where name.hasPrefix("bwfx-mine-"): _ = try DocumentDecoder.decode(MineDocument.self, from: data)
            case "bwfx-cache-summary.json": _ = try DocumentDecoder.decode(CacheSummary.self, from: data)
            default: continue
            }
        }
    }

    @Test func readsTheMultiPanelWall() async throws {
        let wall = try await FixtureWallDataSource().wall(WallFixtureIDs.wide)
        #expect(wall.wall.name == "Wide")
        #expect(wall.wall.panels.count == 2)
        #expect(wall.holds?.holds.count == 6)
        let pinky = try #require(wall.visibleBoulders.first { $0.id == WallFixtureIDs.pinky })
        #expect(pinky.name == "Pinky To(e) Pinky")
        #expect(pinky.grade == "6B")
        #expect(pinky.setBy == "Pia")
        #expect(pinky.holds.count == 6)
        #expect(pinky.holds.contains { $0.type == "Start" })
        #expect(wall.mine.tick(for: WallFixtureIDs.pinky)?.attempts == 1)
    }

    @Test func readsShapesAndComments() async throws {
        let variants = try await FixtureWallDataSource().wall(WallFixtureIDs.variants)
        #expect(variants.holds?.holds.allSatisfy { ($0.shape?.count ?? 0) == 6 } == true)
        let social = try await FixtureWallDataSource().wall(WallFixtureIDs.social)
        let comments = social.comments?.comments ?? []
        #expect(comments.contains { $0.text == "Heel hook the arete" })
        #expect(social.visibleBoulders.contains { $0.isArchived })
    }

    @Test func parsesDotNetDates() throws {
        let seven = try #require(DocumentDecoder.parseDate("2026-11-28T01:55:29.8012345+00:00"))
        let none = try #require(DocumentDecoder.parseDate("2026-11-28T01:55:29+00:00"))
        #expect(abs(seven.timeIntervalSince(none) - 0.8012345) < 0.001)
    }
}
