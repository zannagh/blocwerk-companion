import Foundation
import Testing
@testable import Blocwerk

/// The offline replay over the small synthetic package in `TestFixtures/scan-replay-mini`
/// (made by `scripts/make-replay-fixture.swift`): a wall with an overhang and a side wall, filmed
/// by a far pass, two close passes from the sides, one from low down and a short look at the
/// side wall.
struct ScanReplayTests {
    static let fixture = URL(filePath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent()
        .appending(path: "TestFixtures/scan-replay-mini")

    @Test func replaysEveryFrameOfThePackage() throws {
        let result = try ScanReplay(package: Self.fixture).run()

        #expect(result.frameCount == 70)
        #expect(result.greenByMinute.count == 1)
    }

    @Test func findsTheWallAndCoversWhatThePathFilmed() throws {
        let session = try #require(try ScanReplay(package: Self.fixture).run().session)
        let map = session.map
        var green: [WallSurfaceKind: Float] = [:]
        var total: [WallSurfaceKind: Float] = [:]
        for (key, index) in map.wall.segmentOf {
            guard let surfel = map.surfels[key] else {
                continue
            }
            let kind = map.wall.segments[index].kind
            total[kind, default: 0] += surfel.area
            if map.status(of: surfel) == .green {
                green[kind, default: 0] += surfel.area
            }
        }

        #expect(Set(total.keys) == [.wall, .overhang, .leftSideWall])
        #expect(abs((total[.wall] ?? 0) - 8) < 1)
        #expect((green[.wall] ?? 0) / (total[.wall] ?? 1) > 0.9)
        #expect((green[.overhang] ?? 0) / (total[.overhang] ?? 1) > 0.9)
        // The side wall was only glanced at.
        #expect((green[.leftSideWall] ?? 0) / (total[.leftSideWall] ?? 1) < 0.7)
        #expect(map.wall.floor.map { abs($0 + 1.4) < 0.05 } == true)
    }

    @Test func readsTheMeshAndTheDepthMapsBack() throws {
        let replay = ScanReplay(package: Self.fixture)
        let mesh = try replay.mesh()
        var depthFrames = 0
        try replay.forEachFrame { frame in
            if frame.depth != nil {
                depthFrames += 1
            }
        }

        #expect(mesh.faceCount > 500)
        #expect(depthFrames == 70)
    }
}
