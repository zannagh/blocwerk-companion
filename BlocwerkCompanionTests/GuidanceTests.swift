import Testing
import simd
@testable import Blocwerk

struct MotionGuardTests {
    @Test func showsOnlyAfterHalfASecondAndLeavesAfterCalming() {
        var guardian = MotionGuard()
        func step(_ blur: Float, _ time: Double) -> Bool {
            guardian.update(blur: blur, at: time)
        }

        #expect(!step(4, 0))
        #expect(!step(4, 0.4))
        #expect(step(4, 0.6))
        // Between release and limit: stays.
        #expect(step(2.7, 0.8))
        #expect(step(1.0, 1.0))
        #expect(!step(1.0, 1.3))
    }

    @Test func blurThatStillMeasuresSharpDoesNotShow() {
        var guardian = MotionGuard()
        let first = guardian.update(blur: 2.8, at: 0)
        let later = guardian.update(blur: 2.8, at: 2)
        #expect(!first && !later)
        #expect(CoverageRules.steadyBlurPixels == 3)
    }

    @Test func aShortJerkDoesNotShow() {
        var guardian = MotionGuard()
        var shown: [Bool] = []

        for (index, blur) in [Float(5), 5, 1, 5, 5, 1].enumerated() {
            shown.append(guardian.update(blur: blur, at: Double(index) * 0.2))
        }

        #expect(!shown.contains(true))
    }

    @Test func blurCountsTheWholeTurnAndSideways() {
        let a = CoverageFixtures.camera(at: [0, 0, 0], lookingAt: [0, 0, -1])
        var rolled = a
        rolled.transform = a.transform * simd_float4x4(simd_quatf(angle: 0.1, axis: [0, 0, 1]))
        let moved = CoverageFixtures.camera(at: [0.1, 0, 0], lookingAt: [0.1, 0, -1])

        #expect(MotionBlur.pixels(from: a, to: rolled, interval: 1, exposureDuration: 0.002, distance: 1) > 0.09)
        #expect(abs(MotionBlur.pixels(from: a, to: moved, interval: 1, exposureDuration: 0.002, distance: 1) - 0.1) < 1e-3)
    }
}

struct TargetHintTests {
    private func map(view camera: CoverageCamera? = nil) -> SurfelMap {
        var map = SurfelMap()
        map.setMesh(CoverageFixtures.wallMesh())
        if let camera {
            map.observe(camera, visibility: AlwaysVisible())
        }
        return map
    }

    @Test func farAwayTheHintSaysHowCloseToCome() throws {
        // 640 px wide test camera (fx 500): 2 mm per pixel needs 1 m or less.
        let far = CoverageFixtures.camera(at: [1, 0.5, 1.5], lookingAt: [1, 0.5, -2])
        var map = map()
        map.greenMillimetresPerPixel = 2
        map.observe(far, visibility: AlwaysVisible())
        let target = try #require(TargetFinder.target(in: map, camera: far, previous: nil))

        let hint = TargetHint.hint(for: target, map: map, camera: far)

        #expect(target.need == .closer)
        #expect(hint == .target(.thisArea, .closer(now: 3.5, need: 1.0), .ahead))
        #expect(hint.text == "This area: step closer (now 3.5 m, need ≤ 1.0 m)")
    }

    @Test func anOverhangAboveIsNamedSo() {
        let target = HintTarget(segment: 0, kind: .overhang, need: .fromBelow, centre: [0, 2, -1], normal: [0, -0.7, 0.7], area: 1)
        let camera = CoverageFixtures.camera(at: [0, 0, 0], lookingAt: [0, 0, -1])

        #expect(TargetHint.place(of: target, direction: .up, camera: camera) == .overhangAbove)
        #expect(CaptureHint.target(.overhangAbove, .fromBelow, .up).text == "Overhang above you: film it from below")
        #expect(CaptureHint.target(.surface(.leftSideWall, .left), .fromTheSide, .left).text
            == "Left side wall: one more view from the side")
    }

    @Test func aTargetStaysUntilAnotherClearlyWins() throws {
        let camera = CoverageFixtures.camera(at: [0.5, 0.5, -0.8], lookingAt: [0.5, 0.5, -2])
        let map = map()
        let first = try #require(TargetFinder.target(in: map, camera: camera, previous: nil))
        let turned = CoverageFixtures.camera(at: [0.5, 0.5, -0.8], lookingAt: [1.5, 0.5, -2])

        let next = TargetFinder.target(in: map, camera: turned, previous: first)

        #expect(next?.segment == first.segment && next?.need == first.need)
    }
}
