import Foundation
import Testing
import simd
@testable import Blocwerk

/// The findings of the fourth review: out-of-reach and confined surfels, which surfels count,
/// the overlay chunks and the server's value ranges.
struct ReviewFourTests {
    private func mesh(_ corners: [SIMD3<Float>], classification: UInt8 = 1) -> MeshSnapshot {
        var mesh = MeshSnapshot()
        for triangle in [
            SurfaceTriangle(a: corners[0], b: corners[1], c: corners[2]),
            SurfaceTriangle(a: corners[0], b: corners[2], c: corners[3]),
        ] {
            for piece in triangle.split(spacing: 0.08) {
                mesh.append(vertices: [piece.a, piece.b, piece.c], indices: [0, 1, 2], classifications: [classification])
            }
        }
        return mesh
    }

    @Test func theTopOfATallWallIsDoneWithAViewFromBelow() throws {
        var map = SurfelMap()
        let floor = mesh([[-1, 0, 0], [3, 0, 0], [3, 0, -2], [-1, 0, -2]], classification: 2)
        map.setMesh(mesh([[0, 0.001, -2], [2, 0.001, -2], [2, 4.5, -2], [0, 4.5, -2]]).merged(with: floor))
        let top = try #require(map.surfels.values.first { $0.centre.y > 4.3 })
        let middle = try #require(map.surfels.values.first { abs($0.centre.y - 1.5) < 0.06 })
        // Arms up, 1.5 m out: 56° off the normal, as sharp as the gap allows.
        let camera = CoverageFixtures.camera(at: [top.centre.x, 2.2, -0.5], lookingAt: top.centre)

        map.observe(camera, visibility: AlwaysVisible())

        #expect(map.isRelaxed(top) && !map.isRelaxed(middle))
        #expect(map.views[top.key]?.bins.contains(.frontal) == false)
        #expect(map.status(of: top) == .green)
    }

    @Test func onlyTheWallNearTheReferenceCounts() {
        var map = SurfelMap()
        let wall = mesh([[0, 0.001, -2], [2, 0.001, -2], [2, 2, -2], [0, 2, -2]])
        let side = mesh([[3, 0.001, -2], [3, 0.001, 0], [3, 2, 0], [3, 2, -2]])
        let ceiling = mesh([[0, 3, -2], [2, 3, -2], [2, 3, 0], [0, 3, 0]], classification: 3)
        map.setMesh(wall.merged(with: side).merged(with: ceiling))
        let all = map.surfels.count

        map.setReference(ReferencePlane(point: [1, 1, -2], normal: [0, 0, 1]))

        #expect(map.counted.count == 400 && all > 1000)
        #expect(map.summary.patchCount == 400)
        map.setReference(ReferencePlane(point: [3, 1, -1], normal: [-1, 0, 0]))
        #expect(map.counted.count == 400 && !map.counted.contains(SurfelKey([1.05, 1.05, -2])))
    }

    @Test func insideCornersAndPeopleDoNotConfine() {
        var map = SurfelMap()
        let back = mesh([[0, 0.001, -2], [2, 0.001, -2], [2, 2, -2], [0, 2, -2]])
        let corner = mesh([[0, 0.001, -1], [0, 0.001, -2], [0, 2, -2], [0, 2, -1]])
        // Facing the wall, 40 cm in front of it, not classified as wall.
        let person = mesh(Array([[0.5, 0.5, -1.6], [1.5, 0.5, -1.6], [1.5, 1.8, -1.6], [0.5, 1.8, -1.6]].reversed()), classification: 0)

        map.setMesh(back.merged(with: corner).merged(with: person))

        #expect(!map.confined.contains(SurfelKey([0.05, 1.05, -2])))
        #expect(!map.confined.contains(SurfelKey([1.05, 1.05, -2])))
    }

    @Test func overlayChunksChangeOnlyWhereColoursChange() {
        var map = SurfelMap()
        map.setMesh(mesh([[0, 0.001, -2], [3, 0.001, -2], [3, 1, -2], [0, 1, -2]]))
        let before = Dictionary(uniqueKeysWithValues: map.overlay().map { ($0.id, $0.fingerprint) })

        map.observe(CoverageFixtures.camera(at: [0.5, 0.5, -1.4], lookingAt: [0.5, 0.5, -2]), visibility: AlwaysVisible())
        let after = Dictionary(uniqueKeysWithValues: map.overlay().map { ($0.id, $0.fingerprint) })

        #expect(before.count == 3)
        #expect(after.filter { before[$0.key] != $0.value }.count == 1)
        #expect(StripImage(cells: [StripCell(position: [0, 0], status: .green)]) != nil)
    }

    @Test func outOfRangeCameraValuesAreClampedOrLeftOut() {
        let odd = CameraState(lensPosition: 1.2, iso: 200, exposureDurationSeconds: 3, whiteBalanceGains: [0.5, 1, 20])
        let broken = CameraState(lensPosition: 0.5, iso: 0, exposureDurationSeconds: 0.01, whiteBalanceGains: [1, 1, 1])

        #expect(odd.sanitized == CameraState(lensPosition: 1, iso: 200, exposureDurationSeconds: 0.999, whiteBalanceGains: [1, 1, 16]))
        #expect(broken.sanitized == nil)
        let lock = ExposureLock(.unlocked(from: broken), at: 5, withFlags: true)
        #expect(lock.iso >= 1 && lock.exposureLocked == false && lock.whiteBalanceRed >= 1)
    }

    @Test func aRecordingWithoutACameraLockStillWritesOne() async throws {
        let root = Fixtures.temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: root) }
        let recorder = CaptureRecorder(root: root, manifest: Fixtures.manifest(), firstSegment: SegmentPlan(cameraLock: nil))
        try await recorder.record(Fixtures.frame(at: 1, withDepth: false))
        try await Task.sleep(for: .milliseconds(40))
        try await recorder.record(Fixtures.frame(at: 1.04, withDepth: false))

        _ = try await recorder.finish()

        let manifest = await recorder.manifest
        #expect(manifest.exposureLock?.focusLocked == false && manifest.exposureLock?.exposureLocked == false)
        #expect(manifest.segments.first?.exposureLock?.focusLocked == false)
    }
}
