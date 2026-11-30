import Foundation
import Testing
@testable import Blocwerk

/// The offline replay over the small synthetic package in `TestFixtures/scan-replay-mini`
/// (made by `scripts/make-replay-fixture.swift`): a wall with an overhang and a side wall, filmed
/// in the four stages at a walking pace: a far pass there and back, straight strips at 1 m with
/// the overhang from below, the same from 30° to the left, a short look at the side wall, and a
/// closing far pass back to the start.
struct ScanReplayTests {
    static let fixture = URL(filePath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent()
        .appending(path: "TestFixtures/scan-replay-mini")

    @Test func replaysEveryFrameOfThePackage() throws {
        let result = try ScanReplay(package: Self.fixture).run()

        #expect(result.frameCount == 377)
        #expect(result.greenByMinute.count == 4)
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
        #expect((green[.overhang] ?? 0) / (total[.overhang] ?? 1) > 0.7)
        // The side wall was only glanced at.
        #expect((green[.leftSideWall] ?? 0) / (total[.leftSideWall] ?? 1) < 0.7)
        #expect(map.wall.floor.map { abs($0 + 1.4) < 0.05 } == true)
    }

    @Test func theStagesFollowTheWalk() throws {
        var replay = ScanReplay(package: Self.fixture)
        // The side wall was only glanced at: the climber skips to the closing pass when it starts.
        replay.skips = [158]
        let result = try replay.run()
        let starts = result.stageStarts

        // A minute of far pass, then the straight strips…
        #expect(abs((starts[.closeStrips] ?? 0) - 60) < 2)
        // … done within the two sets of strips, before the side wall…
        #expect((starts[.specialAreas] ?? 0) < 130)
        // … and the closing far pass ends near the start after 20 s of far filming.
        #expect(starts[.closingPass] == 158)
        #expect(result.completedAt.map { $0 >= 178 && $0 < 189 } == true)
        // Far views never turn the wall green.
        #expect(result.greenByMinute[0] == 0)
        #expect(result.summary.mainGreenShare > 0.85)
        #expect(result.slowerShare < 0.05)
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
        #expect(depthFrames == 377)
    }
}
