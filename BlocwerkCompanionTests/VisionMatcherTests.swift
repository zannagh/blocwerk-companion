import Foundation
import Testing
import UIKit
@testable import Blocwerk

/// The real comparison. The simulator may have no model to run it with, which is a known issue and not a pass.
struct VisionMatcherTests {
    private func file(_ data: Data) throws -> URL {
        let url = FileManager.default.temporaryDirectory.appending(path: "\(UUID().uuidString).jpg")
        try data.write(to: url)
        return url
    }

    @Test func aPhotoIsClosestToItsOwnPanel() async throws {
        let source = FixtureWallDataSource()
        let panels = try await source.wall(WallFixtureIDs.wide).wall.panels
        var references: [PanelCell: Data] = [:]
        for panel in panels {
            let sha = try #require(panel.sha)
            references[PanelCell(col: panel.col, row: panel.row)] =
                try await source.image(wallId: WallFixtureIDs.wide, sha: sha, width: 1280)
        }
        let right = PanelPhotoSupport.right
        let photo = try file(try await PanelPhotoImage.jpeg(try #require(references[right])))
        await withKnownIssue("No feature print in this simulator", isIntermittent: true) {
            let found = try await VisionPanelImageMatcher().distances(from: photo, to: references)
            #expect(found[right]! < found[.centre]!)
        }
    }

    @Test func smallPhotosAreRefusedInsteadOfMixedUp() async throws {
        let photo = try file(PanelPhotoSupport.jpeg())
        await #expect(throws: PanelMatchError.self) {
            try await VisionPanelImageMatcher().distances(from: photo, to: [.centre: PanelPhotoSupport.jpeg()])
        }
        await #expect(throws: PanelMatchError.unreadable) {
            try await VisionPanelImageMatcher().distances(from: photo, to: [.centre: Data()])
        }
    }
}
