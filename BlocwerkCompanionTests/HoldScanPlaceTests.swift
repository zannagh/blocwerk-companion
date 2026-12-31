@testable import Blocwerk
import simd
import Testing

/// Finding the hold and the wall: from depth, from the computed points and from the camera places.
struct HoldScanPlaceTests {
    @Test func theFitFindsScaleTurnAndShiftInSpiteOfWrongPictures() throws {
        let truth = SimilarityFit(
            scale: 0.4, rotation: simd_quatf(angle: 2.2, axis: simd_normalize([1, -1, 0.5])), translation: [5, 1, -3])
        var pairs = Self.dome(around: .zero).map { PointPair(from: $0, to: truth.apply($0)) }
        pairs[3].to += [0.3, 0, 0]

        let fit = try #require(SimilarityFit.robustFit(pairs))

        #expect(abs(fit.scale - 0.4) < 1e-4)
        #expect(simd_distance(fit.apply([0.1, 0.2, 0.3]), truth.apply([0.1, 0.2, 0.3])) < 1e-3)
        #expect(fit.error < 1e-3)
    }

    @Test func aFitNeedsPointsThatSpread() {
        let same = PointPair(from: [1, 1, 1], to: [2, 2, 2])
        #expect(SimilarityFit.fit(Array(repeating: same, count: 9)) == nil)
        #expect(SimilarityFit.fit([same]) == nil)
    }

    @Test func theWallIsFoundBehindTheHolds() throws {
        var random = SeededGenerator(state: 1)
        let wall = (0..<600).map { _ in
            SIMD3<Float>.random(in: -0.3...0.3, using: &random) * [1, 1, 0] + [0, 0, .random(in: -0.002...0.002, using: &random)]
        }
        let holds = (0..<300).map { _ in
            SIMD3<Float>.random(in: -0.1...0.1, using: &random) * [1, 1, 0] + [0, 0, .random(in: 0.02...0.08, using: &random)]
        }

        let plane = try #require(PlaneFit.wall(in: wall + holds, tolerance: 0.004)).facing([0, 0, 1])

        #expect(plane.normal.z > 0.9995)
        #expect(abs(plane.height(of: .zero)) < 0.001)
    }

    @Test func theCamerasLookAtTheHold() throws {
        let hold = SIMD3<Float>(0.4, 1.5, -1)
        let poses = Self.dome(around: hold).map { Self.camera(at: $0, looking: hold) }

        #expect(simd_distance(try #require(ViewCentre.of(poses)), hold) < 1e-3)
        #expect(ViewCentre.of(Array(repeating: poses[0], count: 5)) == nil)
    }

    @Test func depthBecomesPointsInFrontOfTheCamera() {
        let lens = CameraIntrinsics(fx: 100, fy: 100, cx: 50, cy: 50, width: 100, height: 100)
        let depth = [Float](repeating: 2, count: 100)
        var camera = matrix_identity_float4x4
        camera.columns.3 = [0, 0, 5, 1]

        let points = DepthCloud.points(depth: depth, width: 10, lens: lens, camera: camera)

        #expect(points.count == 25)
        #expect(points.allSatisfy { abs($0.z - 3) < 1e-5 })
        // The first value is up and to the left.
        #expect(points[0].x < 0 && points[0].y > 0)
    }

    @Test func theRuleShootsOnlyFromANewPlaceInReach() {
        let box = HoldBox(plane: HoldPlane(point: .zero, normal: [0, 0, 1]), around: .zero, width: 0.25)
        let rule = HoldShotRule(box: box)
        func answer(_ place: SIMD3<Float>, speed: Float = 0.1, taken: [SIMD3<Float>] = []) -> HoldShotRule.Answer {
            rule.answer(camera: Self.camera(at: place, looking: box.target), speed: speed, turn: 0, taken: taken)
        }

        #expect(answer([0, 0, 0.5]) == .shoot)
        #expect(answer([0, 0, 0.5], taken: [[0, 0, 1]]) == .moveOn)
        #expect(answer([0, 0, 0.5], speed: 1) == .tooFast)
        #expect(answer([0, 0, 0.27]) == .tooClose)
        #expect(HoldShotRule(box: HoldBox(plane: box.plane, around: .zero, width: 0.1)).distances.lowerBound == 0.28)
        #expect(answer([0, 0, 2]) == .tooFar)
        #expect(answer([0.5, 0, 0.07]) == .tooFlat)
        let away = Self.camera(at: [0, 0, 0.5], looking: [2, 0, 0])
        #expect(rule.answer(camera: away, speed: 0, turn: 0, taken: []) == .lookAtHold)
    }

    @Test func theDialFillsFromAllSides() {
        #expect(HoldCoverage.field(of: [0, 0, 1]) == HoldCoverage.Field(ring: 0, index: 0))
        #expect(HoldCoverage.field(of: [1, 0, 1.5]) == HoldCoverage.Field(ring: 1, index: 0))
        #expect(HoldCoverage.field(of: [0, 1, 1.5]) == HoldCoverage.Field(ring: 1, index: 2))
        #expect(HoldCoverage.field(of: [0, 0, -1]) == nil)
        var coverage = HoldCoverage()
        for angle in stride(from: Float(0), to: 2 * .pi, by: 0.1) {
            for tilt in [Float(0.05), 0.5, 1.1] {
                coverage.add([sin(tilt) * cos(angle), sin(tilt) * sin(angle), cos(tilt)])
            }
        }
        #expect(coverage.isComplete)
    }

    /// Places on a dome of 40 cm.
    private static func dome(around middle: SIMD3<Float>) -> [SIMD3<Float>] {
        (0..<20).map { index in
            let turn = Float(index) * 0.9
            let tilt = 0.2 + Float(index) * 0.045
            return middle + 0.4 * SIMD3(sin(tilt) * cos(turn), sin(tilt) * sin(turn), cos(tilt))
        }
    }

    private static func camera(at place: SIMD3<Float>, looking target: SIMD3<Float>) -> simd_float4x4 {
        let back = simd_normalize(place - target)
        let right = simd_normalize(simd_cross([0, 1, 0], back))
        return simd_float4x4(SIMD4(right, 0), SIMD4(simd_cross(back, right), 0), SIMD4(back, 0), SIMD4(place, 1))
    }
}
