import Testing
import simd
@testable import Blocwerk

/// Roofs and overhangs: patches facing down must be reachable to green from where a climber can
/// stand, in front of and below them.
struct DownFacingCoverageTests {
    private let box = WallBox(floorStart: [0, 0, -2], floorEnd: [2, 0, -2], height: 3, front: 1.5)

    private func patch(normal: SIMD3<Float>, at centre: SIMD3<Float> = [1, 2.6, -1.4]) -> CoveragePatch {
        CoveragePatch(
            key: PatchKey(x: 0, y: 0, z: 0), centre: centre, normal: simd_normalize(normal), area: 0.01,
            wallPosition: [1, 2.6])
    }

    private func views(of patch: CoveragePatch, from cameras: [SIMD3<Float>]) -> PatchViews {
        var views = PatchViews()
        for camera in cameras {
            if let bin = ViewClassifier.bin(of: patch, from: camera, wallRight: box.right) {
                views.add(bin)
            }
        }
        return views
    }

    @Test func aRoofSeenFromUnderneathAndBothSidesTurnsGreen() {
        let roof = patch(normal: [0, -1, 0])
        let cameras: [SIMD3<Float>] = [
            [1, 1.3, -1.4], [1.05, 1.3, -1.35], [0.2, 1.4, -1.2], [1.8, 1.4, -1.2], [1, 1.5, -0.6],
        ]

        let views = views(of: roof, from: cameras)

        #expect(roof.facesDown)
        #expect(views.bins.contains(.frontal) && views.bins.contains(.lookingUp))
        #expect(views.status(facesDown: true) == .green)
    }

    @Test func aThirtyDegreeOverhangViewedAlongItsNormalLooksUp() throws {
        let normal = SIMD3<Float>(0, -sin(Float.pi / 6), cos(Float.pi / 6))
        let overhang = patch(normal: normal, at: [1, 2.2, -1.5])

        let bin = try #require(ViewClassifier.bin(of: overhang, from: overhang.centre + normal * 1.2, wallRight: box.right))

        #expect(bin == [.frontal, .lookingUp])
    }

    @Test func aViewFromLevelOrAboveDoesNotCountAsLookingUp() throws {
        let overhang = patch(normal: [0, -0.5, 0.866], at: [1, 1.5, -1.7])

        let level = try #require(ViewClassifier.bin(of: overhang, from: [1, 1.5, -0.5], wallRight: box.right))

        #expect(!level.contains(.lookingUp))
        #expect(PatchViews(count: 5, bins: [.frontal, .fromLeft, .fromRight]).status(facesDown: true) == .yellow)
    }
}
