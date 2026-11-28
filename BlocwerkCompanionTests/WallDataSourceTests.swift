import Foundation
import Testing
@testable import Blocwerk

struct WallDataSourceTests {
    @Test func listsTheWallsByName() async throws {
        let walls = try await FixtureWallDataSource().wallSummaries()
        #expect(walls.count == 10)
        #expect(walls.map(\.name) == walls.map(\.name).sorted { $0.localizedCaseInsensitiveCompare($1) == .orderedAscending })
        let wide = try #require(walls.first { $0.id == WallFixtureIDs.wide })
        #expect(wide.boulderCount == 4)
        #expect(WallPaths.isSha(wide.photoSha))
    }

    @Test func countsNoArchivedBoulders() async throws {
        let social = try #require(try await FixtureWallDataSource().wallSummaries().first { $0.id == WallFixtureIDs.social })
        let all = try await FixtureWallDataSource().wall(WallFixtureIDs.social).visibleBoulders
        #expect(social.boulderCount == all.count { !$0.isArchived })
        #expect(social.boulderCountText == "\(social.boulderCount!) boulders")
    }

    @Test func loadsAThumbnail() async throws {
        let wide = try #require(try await FixtureWallDataSource().wallSummaries().first { $0.id == WallFixtureIDs.wide })
        let bytes = try await FixtureWallDataSource().image(wallId: wide.id, sha: wide.photoSha!, width: 640)
        #expect(bytes.count > 1000)
    }

    @Test func unknownWallIsNotFound() async {
        await #expect(throws: WallDataError.self) {
            try await FixtureWallDataSource().wall(UUID())
        }
    }

    @Test(arguments: [
        ("/api/me/cache-summary", "bwfx-cache-summary.json"),
        ("/api/walls/abc/docs", "bwfx-docs-abc.json"),
        ("/api/me/walls/abc/mine", "bwfx-mine-abc.json"),
        ("/api/walls/abc/d/holds/ff", "bwfx-holds-ff.json"),
        ("/api/walls/abc/a/ff/640", "bwfx-a-ff-640.jpg"),
    ])
    func mapsRoutesToFixtureFiles(path: String, file: String) {
        #expect(FixtureWallDataSource.fileName(for: path) == file)
    }

    @Test func storesOnlyImmutableDocuments() {
        let sha = String(repeating: "a", count: 64)
        #expect(HTTPWallDataSource.storeKey(for: "/api/walls/w/d/wall/\(sha)") == "wall-\(sha).json")
        #expect(HTTPWallDataSource.storeKey(for: "/api/walls/w/docs") == nil)
        #expect(HTTPWallDataSource.storeKey(for: "/api/walls/w/d/wall/../x") == nil)
    }

    @Test func mineMarksKeepTheLastTick() {
        let id = UUID()
        let first = MineDocumentTick(boulderId: id, attempts: 1, sent: false, flashed: false, lastAt: .now)
        let last = MineDocumentTick(boulderId: id, attempts: 3, sent: true, flashed: false, lastAt: .now)
        let marks = MineMarks(ticks: [first, last], favourites: [id], projects: [])
        #expect(marks.tick(for: id)?.attempts == 3)
        #expect(marks.isSent(id))
        #expect(!marks.isFlashed(id))
        #expect(marks.isFavourite(id))
        #expect(!marks.isProject(id))
    }
}
