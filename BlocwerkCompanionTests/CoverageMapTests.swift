import Testing
import simd
@testable import Blocwerk

struct CoverageMapTests {
    private let box = CoverageFixtures.box

    @Test func samplesFormTenCentimetrePatchesCoveringTheWall() {
        let patches = PatchBuilder.patches(from: CoverageFixtures.wallSamples(), in: box)
        let area = patches.values.reduce(0) { $0 + $1.area }

        // The bottom 5 cm are floor margin: 20 columns × 10 rows, the lowest row half.
        #expect(patches.count == 200)
        #expect(abs(area - 1.9) < 0.05)
        #expect(patches.values.allSatisfy { simd_distance($0.normal, [0, 0, 1]) < 1e-4 })
    }

    @Test func leavesOutFloorMatsAndSurfacesOutsideTheBox() {
        let samples = [
            SurfaceSample(position: [1, 0.01, -1.5], normal: [0, 1, 0], area: 0.01),
            SurfaceSample(position: [1, 0.3, -1.5], normal: [0, 1, 0], area: 0.01),
            SurfaceSample(position: [1, 0.5, 0], normal: [0, 0, 1], area: 0.01),
            SurfaceSample(position: [1, 0.9, -1.5], normal: [0, 1, 0], area: 0.01),
        ]

        let patches = PatchBuilder.patches(from: samples, in: box)

        #expect(patches.count == 1)
        #expect(patches.values.first?.centre.y == 0.9)
    }

    @Test func classifiesViewsByAngleAndDistance() throws {
        let patch = try #require(PatchBuilder.patches(from: CoverageFixtures.wallSamples(), in: box)
            .values.first { simd_distance($0.centre, [1.05, 0.55, -2]) < 0.01 })
        let right = box.right
        func bin(_ camera: SIMD3<Float>) -> ViewBins? {
            ViewClassifier.bin(of: patch, from: camera, wallRight: right)
        }

        #expect(bin([1.05, 0.55, -0.8]) == .frontal)
        #expect(bin([1.85, 0.55, -1]) == .fromRight)
        #expect(bin([0.25, 0.55, -1]) == .fromLeft)
        #expect(bin([1.05, 1.35, -1]) == .fromAbove)
        #expect(bin([1.05, -0.25, -1]) == [.fromBelow, .lookingUp])
        #expect(bin([1.05, 0.55, -1.8]) == nil)
        #expect(bin([1.05, 0.55, 1]) == nil)
        #expect(bin([3.5, 0.55, -1.8]) == nil)
    }

    @Test func greenNeedsFrontalTwoObliqueBinsAndFourViews() {
        var views = PatchViews()
        #expect(views.status(facesDown: false) == .red)
        views.add(.frontal)
        #expect(views.status(facesDown: false) == .orange)
        views.add(.frontal)
        views.add(.frontal)
        views.add(.fromLeft)
        #expect(views.status(facesDown: false) == .yellow)
        views.add(.fromRight)
        #expect(views.status(facesDown: false) == .green)
        #expect(views.status(facesDown: true) == .yellow)
        #expect(views.onlyMissesBelow(facesDown: true))
        views.add(.fromBelow)
        #expect(views.status(facesDown: true) == .yellow)
        views.add([.frontal, .lookingUp])
        #expect(views.status(facesDown: true) == .green)
    }

    @Test func standingStillAddsOneView() {
        var map = CoverageMap(box: box)
        map.setSurface(CoverageFixtures.wallSamples())
        let camera = CoverageFixtures.camera(at: [1, 0.5, -0.8], lookingAt: [1, 0.5, -2])

        let first = map.observe(camera, visibility: AlwaysVisible())
        let second = map.observe(camera, visibility: AlwaysVisible())

        #expect(first.counted && !second.counted)
        #expect(first.seenPatches > 50)
        #expect(map.views.values.allSatisfy { $0.count == 1 })
        #expect(abs((first.medianDistance ?? 0) - 1.3) < 0.2)
    }

    @Test func aSweepFromThreeDirectionsTurnsTheWallGreen() {
        var map = CoverageMap(box: box)
        map.setSurface(CoverageFixtures.wallSamples())
        for offset in [Float(0), -0.9, 0.9] {
            for step in 0...20 {
                let x = Float(step) * 0.1
                let camera = CoverageFixtures.camera(at: [x + offset, 0.5, -0.7], lookingAt: [x, 0.5, -2])
                map.observe(camera, visibility: AlwaysVisible())
            }
        }
        for y in [Float(0.1), 0.9] {
            for step in 0...20 {
                let x = Float(step) * 0.1
                let camera = CoverageFixtures.camera(at: [x, y + (y < 0.5 ? 0.8 : -0.8), -1], lookingAt: [x, y, -2])
                map.observe(camera, visibility: AlwaysVisible())
            }
        }

        #expect(map.summary.greenFraction > 0.8)
        #expect(map.summary.canFinish == (map.summary.greenFraction >= 0.9))
    }

    @Test func measuresDistanceToWhatTheCameraAimsAt() {
        let wide = WallBox(floorStart: [0, 0, -2], floorEnd: [8, 0, -2], height: 1)
        var map = CoverageMap(box: wide)
        let wall = [
            SurfaceTriangle(a: [0, 0, -2], b: [8, 0, -2], c: [8, 1, -2]),
            SurfaceTriangle(a: [0, 0, -2], b: [8, 1, -2], c: [0, 1, -2]),
        ].flatMap { $0.samples(spacing: 0.05) }
        map.setSurface(wall)
        // Looking along the wall at a slant: the far end is in the picture, the aim is close.
        let camera = CoverageFixtures.camera(at: [1, 0.5, -1], lookingAt: [2, 0.5, -2])

        let observation = map.observe(camera, visibility: AlwaysVisible())

        #expect((observation.medianDistance ?? 0) < 1.8)
    }

    @Test func keepsViewsWhenTheSurfaceIsRebuilt() {
        var map = CoverageMap(box: box)
        map.setSurface(CoverageFixtures.wallSamples())
        map.observe(CoverageFixtures.camera(at: [1, 0.5, -0.8], lookingAt: [1, 0.5, -2]), visibility: AlwaysVisible())
        let seen = map.summary.area[.orange] ?? 0

        map.setSurface(CoverageFixtures.wallSamples())

        #expect(seen > 0)
        #expect(abs((map.summary.area[.orange] ?? 0) - seen) < 1e-4)
    }
}
