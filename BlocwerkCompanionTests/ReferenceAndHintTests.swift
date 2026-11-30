import Testing
import simd
@testable import Blocwerk

struct ReferenceAndHintTests {
    @Test func picksTheLargestWallFacingTheCamera() throws {
        var map = SurfelMap()
        map.setMesh(CoverageFixtures.wallMesh())

        let plane = try #require(ReferenceFinder.find(in: map.surfels, camera: [1, 1.5, 0]))

        #expect(simd_distance(plane.direction, [0, 0, 1]) < 1e-3)
        #expect(abs(plane.origin.z + 2) < 0.01)
        #expect(simd_distance(plane.right, [1, 0, 0]) < 1e-3)
        #expect(ReferenceFinder.find(in: map.surfels, camera: [1, 1.5, -4]) == nil)
    }

    @Test func aTapPicksTheSurfaceUnderIt() throws {
        var session = CoverageSession()
        session.setMesh(CoverageFixtures.wallMesh())

        let onWall = session.setReference(at: [0.5, 0.5, -2])
        let inAir = session.setReference(at: [5, 5, 5])

        #expect(onWall && !inAir)
        #expect(session.referenceIsManual)
        #expect(session.map.reference?.origin == [0.5, 0.5, -2])
    }

    @Test func theWeakSpotHintPointsAtTheNearestGap() {
        // The left half is filmed well; then the mesh grows by the right half, not seen yet.
        let full = CoverageFixtures.wallMesh()
        var left = MeshSnapshot()
        for triangle in full.triangles where (triangle.a.x + triangle.b.x + triangle.c.x) / 3 < 1 {
            left.append(vertices: [triangle.a, triangle.b, triangle.c], indices: [0, 1, 2], classifications: [1])
        }
        var map = SurfelMap()
        map.setMesh(left)
        for offset in [Float(0), -0.9, 0.9] {
            for step in 0...10 {
                let x = Float(step) * 0.1
                map.observe(
                    CoverageFixtures.camera(at: [x + offset, 0.5, -0.9], lookingAt: [x, 0.5, -2]),
                    visibility: AlwaysVisible())
            }
        }
        map.setMesh(full)
        let camera = CoverageFixtures.camera(at: [0.5, 0.5, -0.8], lookingAt: [0.5, 0.5, -2])

        let target = TargetFinder.target(in: map, camera: camera, previous: nil)

        #expect(target?.need == .notSeen)
        #expect((target?.centre.x ?? 0) > 1)
        #expect(target.map { TargetHint.hint(for: $0, map: map, camera: camera) } == .target(.surface(.wall, .right), .notSeen, .right))
    }

    @Test func directionsAreSeenFromTheCamera() {
        let camera = CoverageFixtures.camera(at: [0, 0, 0], lookingAt: [0, 0, -1])

        #expect(HintDirection(of: [0, 0, -2], from: camera) == .ahead)
        #expect(HintDirection(of: [-1, 0, -1], from: camera) == .left)
        #expect(HintDirection(of: [0, 1, -1], from: camera) == .up)
        // An upright phone: ARKit's camera x axis points down the screen.
        var portrait = camera
        portrait.transform = camera.transform * simd_float4x4(simd_quatf(angle: -.pi / 2, axis: [0, 0, 1]))
        #expect(HintDirection(of: [0, 1, -1], from: portrait) == .up)
        #expect(HintDirection(of: [1, 0, -1], from: portrait) == .right)
    }
}
