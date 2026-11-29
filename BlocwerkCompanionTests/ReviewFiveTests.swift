import Foundation
import Testing
import simd
@testable import Blocwerk

/// The second review of the review-four fixes: an origin off the floor, the mesh across
/// restarts, and the server's exact value ranges.
struct ReviewFiveTests {
    private func mesh(_ corners: [SIMD3<Float>], classification: UInt8 = 1) -> MeshSnapshot {
        var mesh = MeshSnapshot()
        for triangle in [
            SurfaceTriangle(a: corners[0], b: corners[1], c: corners[2]),
            SurfaceTriangle(a: corners[0], b: corners[2], c: corners[3]),
        ] {
            for piece in triangle.split(spacing: 0.1) {
                mesh.append(vertices: [piece.a, piece.b, piece.c], indices: [0, 1, 2], classifications: [classification])
            }
        }
        return mesh
    }

    /// ARKit's origin is where the session started, about 1.3 m above the floor.
    @Test func reachIsMeasuredFromTheFloorNotTheOrigin() throws {
        var map = SurfelMap()
        let floor = mesh([[-1, -1.3, 0], [3, -1.3, 0], [3, -1.3, -2], [-1, -1.3, -2]], classification: 2)
        map.setMesh(mesh([[0, -1.299, -2], [2, -1.299, -2], [2, 3.2, -2], [0, 3.2, -2]]).merged(with: floor))
        map.noteCamera(CoverageFixtures.camera(at: [1, 0.2, 0], lookingAt: [1, 0.2, -2]))
        let top = try #require(map.surfels.values.first { $0.centre.y > 3.1 })
        let chest = try #require(map.surfels.values.first { abs($0.centre.y - 0.25) < 0.06 })

        #expect(abs(map.floorHeight + 1.3) < 0.01)
        #expect(abs(map.phoneHeight - 0.7) < 0.01)
        #expect(SurfelReach.isOutOfReach(top, phoneHeight: map.phoneHeight, floor: map.floorHeight))
        #expect(!SurfelReach.isOutOfReach(chest, phoneHeight: map.phoneHeight, floor: map.floorHeight))
        #expect(map.greenThreshold(for: top) > map.greenThreshold(for: chest))
    }

    @Test func withoutFloorMeshTheFloorIsBelowTheLowestCamera() {
        var map = SurfelMap()
        map.setMesh(mesh([[0, -1, -2], [2, -1, -2], [2, 2, -2], [0, 2, -2]]))
        map.noteCamera(CoverageFixtures.camera(at: [1, 0, 0], lookingAt: [1, 0, -2]))
        map.noteCamera(CoverageFixtures.camera(at: [1, -0.5, 0], lookingAt: [1, 0, -2]))

        #expect(abs(map.floorHeight + 1.5) < 1e-5)
        #expect(abs(map.phoneHeight - 0.5) < 1e-5)
    }

    @Test func resumePausePauseFinishSavesEveryAnchorOnce() {
        let old = UUID()
        let kept = UUID()
        let rebuilt = UUID()
        let piece = mesh([[0, 0, -2], [0.2, 0, -2], [0.2, 0.2, -2], [0, 0.2, -2]])
        var archive = MeshArchive()

        archive.pause(with: [old: piece, kept: piece])
        archive.resumeRebuildsMesh()
        archive.pause(with: [kept: piece, rebuilt: piece])
        archive.pause(with: [kept: piece, rebuilt: piece])
        let final = archive.final(current: [kept: piece, rebuilt: piece], keepsOrigin: true)

        #expect(final.faceCount == 3 * piece.faceCount)
        #expect(archive.retained?.faceCount == 2 * piece.faceCount)
        #expect(archive.final(current: [:], keepsOrigin: false).faceCount == 3 * piece.faceCount)
    }

    @Test func withoutARestartTheCurrentMeshIsTheWholeMesh() {
        let anchor = UUID()
        let piece = mesh([[0, 0, -2], [0.2, 0, -2], [0.2, 0.2, -2], [0, 0.2, -2]])
        var archive = MeshArchive()

        archive.pause(with: [anchor: piece])
        archive.pause(with: [anchor: piece])

        #expect(archive.final(current: [anchor: piece], keepsOrigin: true).faceCount == piece.faceCount)
        #expect(archive.retained == nil)
    }

    @Test func valuesStayInsideTheServersOpenRanges() {
        let notANumber = CameraState(lensPosition: 0.5, iso: 200, exposureDurationSeconds: .nan, whiteBalanceGains: [1, 1, 1])
        let extreme = CameraState(lensPosition: 0.5, iso: 250_000, exposureDurationSeconds: 1, whiteBalanceGains: [1, 1, 1])
        let lock = ExposureLock(
            CameraLockInfo(
                exposureLocked: true, whiteBalanceLocked: true, focusLocked: true,
                exposureDuration: .nan, iso: .infinity, lensPosition: .nan, whiteBalanceGains: [.nan, 2, 3]),
            at: 1)

        #expect(notANumber.sanitized == nil)
        #expect(extreme.sanitized?.iso == 99_999 && extreme.sanitized?.exposureDurationSeconds == 0.999)
        #expect(lock.exposureDurationSeconds > 0 && lock.exposureDurationSeconds < 1)
        #expect(lock.iso > 0 && lock.iso < 100_000 && lock.lensPosition == 0.5 && lock.whiteBalanceRed == 1)
    }

    @Test func theReferenceFollowsWhatHasBeenInViewLongest() {
        var session = CoverageSession()
        let wall = mesh([[0, 0, -2], [3, 0, -2], [3, 2, -2], [0, 2, -2]])
        let side = mesh([[-1, 0, 0], [-1, 0, -2], [-1, 2, -2], [-1, 2, 0]])
        session.setMesh(wall.merged(with: side))
        for step in 0..<20 {
            let frame = CoverageFrame(
                camera: CoverageFixtures.camera(at: [1.5, 1, 0.5], lookingAt: [1.5, 1, -2]),
                timestamp: Double(step) * 0.2, depth: nil, exposureDuration: 0.01, ambientIntensity: 1000)
            _ = session.observe(frame)
        }

        #expect(simd_distance(session.map.reference?.direction ?? .zero, [0, 0, 1]) < 0.01)
    }
}
