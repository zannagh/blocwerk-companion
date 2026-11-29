import Testing
import simd
@testable import Blocwerk

/// Roofs and overhangs: patches facing down must be reachable to green from where a climber can
/// stand, in front of and below them.
struct DownFacingCoverageTests {

    private func patch(normal: SIMD3<Float>, at centre: SIMD3<Float> = [1, 2.6, -1.4]) -> Surfel {
        Surfel(
            key: SurfelKey(x: 0, y: 0, z: 0), centre: centre, normal: simd_normalize(normal), area: 0.01)
    }

    private func views(of patch: Surfel, from cameras: [SIMD3<Float>]) -> SurfelViews {
        var views = SurfelViews()
        for camera in cameras {
            if let view = ViewClassifier.view(of: patch, from: camera) {
                views.add(view, millimetresPerPixel: 0.5, greenMillimetresPerPixel: 1)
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

        let bin = try #require(ViewClassifier.bin(of: overhang, from: overhang.centre + normal * 1.2))

        #expect(bin == [.frontal, .lookingUp])
    }

    @Test func aViewFromLevelOrAboveDoesNotCountAsLookingUp() throws {
        let overhang = patch(normal: [0, -0.5, 0.866], at: [1, 1.5, -1.7])

        let level = try #require(ViewClassifier.bin(of: overhang, from: [1, 1.5, -0.5]))

        #expect(!level.contains(.lookingUp))
    }

    @Test func aSteepViewSeesTheUndersideAndOneFromAboveDoesNot() throws {
        let overhang = patch(normal: [0, -0.5, 0.866], at: [1, 1.5, -1.7])

        let level = try #require(ViewClassifier.view(of: overhang, from: [1, 1.5, -0.5]))
        let above = try #require(ViewClassifier.view(of: overhang, from: [1, 2.2, -0.6]))
        let sides = views(of: overhang, from: [[1, 2.2, -0.6], [0.3, 2.2, -0.7]])

        #expect(level.seesUnderside)
        #expect(!above.seesUnderside)
        #expect(sides.status(facesDown: true) == .yellow)
        #expect(HintNeed(views: sides, facesDown: true, greenMillimetresPerPixel: 1) == .fromBelow)
    }
}
