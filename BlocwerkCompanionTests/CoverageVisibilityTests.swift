import Testing
import simd
@testable import Blocwerk

struct CoverageVisibilityTests {
    @Test func projectsLikeARKit() throws {
        let camera = CoverageFixtures.camera(at: [0, 0, 0], lookingAt: [0, 0, -1])

        let centre = try #require(camera.project([0, 0, -2]))
        let upRight = try #require(camera.project([0.2, 0.1, -1]))

        #expect(centre.pixel == [320, 240] && centre.depth == 2)
        #expect(upRight.pixel.x > 320 && upRight.pixel.y < 240)
        #expect(camera.project([0, 0, 1]) == nil)
        #expect(camera.project([5, 0, -1]) == nil)
    }

    @Test func a16By9ImageIsTheMiddleBandOfA4By3DepthMap() {
        // 4 × 3 depth; only the middle row has the value 2.
        var depth = [Float](repeating: 5, count: 12)
        depth[4...7] = [2, 2, 2, 2]
        let visibility = DepthMapVisibility(
            depth: depth, confidence: nil, width: 4, height: 3, imageWidth: 3840, imageHeight: 2160)
        func seen(_ y: Float) -> Bool {
            visibility.isVisible(ProjectedPoint(pixel: [1920, y], depth: 2))
        }

        // The 2160 image rows span depth rows 0.375 ... 2.625.
        #expect(!seen(0))
        #expect(seen(1080))
        #expect(!seen(2159))
    }

    /// Low confidence counts when the depth agrees: a long recording's far and grazing views
    /// are mostly low confidence, and the pose drifts against the mesh by several centimetres.
    @Test func depthMapHidesPointsBehindSomethingOrWithoutDepth() {
        var visibility = DepthMapVisibility(
            depth: [2, 1, 2, 0], confidence: [2, 2, 0, 2], width: 2, height: 2,
            imageWidth: 640, imageHeight: 480)
        func seen(_ x: Float, _ y: Float, depth: Float = 2) -> Bool {
            visibility.isVisible(ProjectedPoint(pixel: [x, y], depth: depth))
        }

        #expect(seen(10, 10))
        #expect(seen(10, 10, depth: 2.15))
        #expect(!seen(10, 10, depth: 2.4))
        #expect(!seen(400, 10))
        #expect(seen(10, 300))
        #expect(!seen(400, 300))
        visibility.minimumConfidence = 1
        #expect(!seen(10, 300))
    }

    @Test func hintsFollowDistanceBlurLightAndOverhang() {
        var summary = CoverageSummary(area: [.green: 0.5, .yellow: 0.5], patchCount: 100)
        summary.missingBelowCount = 3
        func hints(distance: Float?, blur: Float = 0, ambient: Double = 1000) -> [CaptureHint] {
            CaptureGuidance.hints(for: GuidanceInput(
                observation: FrameObservation(counted: true, seenPatches: 10, medianDistance: distance),
                blurPixels: blur, exposureDuration: 1.0 / 60, ambientIntensity: ambient, summary: summary))
        }

        #expect(hints(distance: 0.3) == [.stepBack, .aimUpIntoOverhang])
        #expect(hints(distance: 2.5).first == .moveCloser)
        #expect(hints(distance: nil).first == .pointAtWall)
        #expect(hints(distance: 1, blur: 3, ambient: 100) == [.slower, .tooDark, .aimUpIntoOverhang])
    }

    @Test func blurGrowsWithTurningSpeed() {
        let a = CoverageFixtures.camera(at: [0, 0, 0], lookingAt: [0, 0, -1])
        let b = CoverageFixtures.camera(at: [0, 0, 0], lookingAt: [0.1, 0, -1])

        let slow = MotionBlur.pixels(from: a, to: b, interval: 1, exposureDuration: 0.01, distance: 1.5)
        let fast = MotionBlur.pixels(from: a, to: b, interval: 0.1, exposureDuration: 0.01, distance: 1.5)

        #expect(slow < 1.5 && fast > 1.5)
    }

    @Test func coverageSessionCountsOnlyWhileRecording() {
        var session = CoverageSession()
        session.setMesh(CoverageFixtures.wallMesh())
        let frame = CoverageFrame(
            camera: CoverageFixtures.camera(at: [1, 0.5, -0.8], lookingAt: [1, 0.5, -2]),
            timestamp: 1, depth: nil, exposureDuration: 0.01, ambientIntensity: 1000)

        let idle = session.observe(frame)
        session.isCounting = true
        let counted = session.observe(frame)

        #expect(idle.display.summary.area[.orange] == nil)
        #expect((counted.display.summary.area[.orange] ?? 0) > 0)
        #expect(counted.display.version > idle.display.version)
    }
}
