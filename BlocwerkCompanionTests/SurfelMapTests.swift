import Testing
import simd
@testable import Blocwerk

struct SurfelMapTests {
    private func map() -> SurfelMap {
        var map = SurfelMap()
        map.setMesh(CoverageFixtures.wallMesh())
        return map
    }

    private func camera(_ position: SIMD3<Float>, _ target: SIMD3<Float>) -> CoverageCamera {
        CoverageFixtures.camera(at: position, lookingAt: target)
    }

    @Test func meshFacesBecomeTenCentimetreSurfels() {
        let map = map()
        let area = map.surfels.values.reduce(0) { $0 + $1.area }

        #expect(map.surfels.count == 200)
        #expect(abs(area - 2) < 0.02)
        #expect(map.surfels.values.allSatisfy { simd_distance($0.normal, [0, 0, 1]) < 1e-4 })
    }

    @Test func floorFacesAreLeftOutAndCeilingFacesKept() {
        var mesh = MeshSnapshot()
        mesh.append(vertices: [[0, 0, 0], [0.1, 0, 0], [0, 0, 0.1]], indices: [0, 2, 1], classifications: [2])
        mesh.append(vertices: [[0, 2.5, 0], [0.1, 2.5, 0], [0, 2.5, 0.1]], indices: [0, 1, 2], classifications: [3])
        var map = SurfelMap()

        map.setMesh(mesh)

        #expect(map.surfels.count == 1)
        #expect(map.surfels.values.first?.facesDown == true)
    }

    @Test func classifiesViewsByAngleAndDistance() throws {
        let surfel = try #require(map().surfels.values.first { simd_distance($0.centre, [1.05, 0.55, -2]) < 0.01 })
        func bin(_ camera: SIMD3<Float>) -> ViewBins? {
            ViewClassifier.bin(of: surfel, from: camera)
        }

        #expect(bin([1.05, 0.55, -0.8]) == .frontal)
        #expect(bin([1.85, 0.55, -1]) == .fromRight)
        #expect(bin([0.25, 0.55, -1]) == .fromLeft)
        #expect(bin([1.05, 1.35, -1]) == .fromAbove)
        #expect(bin([1.05, -0.25, -1]) == [.fromBelow, .lookingUp])
        #expect(bin([1.05, 0.55, -1.8]) == nil)
        #expect(bin([1.05, 0.55, 3]) == nil)
        #expect(bin([5, 0.55, -1.8]) == nil)
    }

    @Test func greenNeedsASharpViewAndASecondAngle() {
        var views = SurfelViews()
        #expect(views.status(facesDown: false) == .red)
        views.add(CoverageFixtures.view(degrees: 0), millimetresPerPixel: 1.5, greenMillimetresPerPixel: 2)
        #expect(views.status(facesDown: false) == .orange)
        views.add(CoverageFixtures.view(degrees: 15), millimetresPerPixel: 1.5, greenMillimetresPerPixel: 2)
        #expect(views.status(facesDown: false) == .orange)
        // The second view may be blurry; the first one was sharp.
        views.add(CoverageFixtures.view(degrees: 30), millimetresPerPixel: 3, greenMillimetresPerPixel: 2)
        #expect(views.status(facesDown: false) == .green)
        #expect(views.status(facesDown: true) == .yellow)
        #expect(views.onlyMissesBelow(facesDown: true))
    }

    @Test func twoBlurryViewsStayYellow() {
        var views = SurfelViews()
        views.add(CoverageFixtures.view(degrees: 0), millimetresPerPixel: 3, greenMillimetresPerPixel: 2)
        views.add(CoverageFixtures.view(degrees: 40), millimetresPerPixel: 3, greenMillimetresPerPixel: 2)

        #expect(views.status(facesDown: false) == .yellow)
        #expect(HintNeed(views: views, facesDown: false, greenMillimetresPerPixel: 2) == .closer)
    }

    @Test func obliqueViewsAreLessSharp() {
        let straight = ViewSample(bin: .frontal, direction: [0, 0, 1], cosine: 1, distance: 2)
        let oblique = ViewSample(bin: .fromLeft, direction: [-0.87, 0, 0.5], cosine: 0.5, distance: 2)

        #expect(abs(straight.millimetresPerPixel(focalLength: 2000) - 1) < 1e-4)
        #expect(abs(oblique.millimetresPerPixel(focalLength: 2000) - 2) < 1e-4)
    }

    @Test func aRepeatedPassChangesNothingAndACloserOneUpgrades() {
        var map = map()
        let far = camera([1, 0.5, 0.2], [1, 0.5, -2])
        let near = camera([1, 0.5, -1.2], [1, 0.5, -2])

        let first = map.observe(far, visibility: AlwaysVisible())
        let views = map.views
        let again = map.observe(far, visibility: AlwaysVisible())
        let closer = map.observe(near, visibility: AlwaysVisible())

        #expect(first.counted && !again.counted && closer.counted)
        #expect(map.views != views)
        let key = SurfelKey([1.05, 0.55, -2])
        #expect((map.views[key]?.bestMillimetresPerPixel ?? 9) < (views[key]?.bestMillimetresPerPixel ?? 0))
    }

    @Test func aSweepFromThreeDirectionsTurnsTheWallGreen() {
        var map = map()
        // The test camera is 640 pixels wide.
        map.greenMillimetresPerPixel = 3
        for offset in [Float(0), -0.9, 0.9] {
            for step in 0...20 {
                let x = Float(step) * 0.1
                map.observe(camera([x + offset, 0.5, -0.7], [x, 0.5, -2]), visibility: AlwaysVisible())
            }
        }
        for y in [Float(0.1), 0.9] {
            for step in 0...20 {
                let x = Float(step) * 0.1
                map.observe(camera([x, y + (y < 0.5 ? 0.8 : -0.8), -1], [x, y, -2]), visibility: AlwaysVisible())
            }
        }

        #expect(map.summary.greenFraction > 0.8)
    }

    @Test func measuresDistanceToWhatTheCameraAimsAt() {
        var map = SurfelMap()
        let wall = [
            SurfaceTriangle(a: [0, 0, -2], b: [8, 0, -2], c: [8, 1, -2]),
            SurfaceTriangle(a: [0, 0, -2], b: [8, 1, -2], c: [0, 1, -2]),
        ].flatMap { $0.samples(spacing: 0.05) }
        map.setSurface(wall)

        let observation = map.observe(camera([1, 0.5, -1], [2, 0.5, -2]), visibility: AlwaysVisible())

        #expect((observation.medianDistance ?? 0) < 1.8)
    }

    @Test func keepsViewsWhenTheMeshIsRebuilt() {
        var map = map()
        map.observe(camera([1, 0.5, -0.8], [1, 0.5, -2]), visibility: AlwaysVisible())
        let seen = map.summary.area[.orange] ?? 0

        map.setMesh(CoverageFixtures.wallMesh())

        #expect(seen > 0)
        #expect(abs((map.summary.area[.orange] ?? 0) - seen) < 1e-4)
    }

    @Test func colouresTheMeshByItsSurfels() {
        var map = map()
        map.observe(camera([1, 0.5, -0.8], [1, 0.5, -2]), visibility: AlwaysVisible())

        let overlay = map.overlay().flatMap(\.groups)
        let triangles = overlay.reduce(0) { $0 + $1.indices.count / 3 }

        #expect(triangles == map.triangles.count)
        #expect(Set(overlay.map(\.tone)).isSuperset(of: [.coverage(.red), .coverage(.orange)]))
        #expect(!overlay.contains { $0.tone == .coverage(.green) })
    }

    @Test func tintsTheWholeWallBeforeRecording() {
        let overlay = map().overlay(tinted: true).flatMap(\.groups)

        #expect(Set(overlay.map(\.tone)) == [.wall])
    }
}

struct ConfinedSurfelTests {
    /// Two walls 0.3 m apart facing each other, like a narrow alcove.
    private func alcove() -> SurfelMap {
        var mesh = MeshSnapshot()
        // Each wall faces the other one.
        let left: [SIMD3<Float>] = [[0, 0.001, -1], [0, 0.001, -2], [0, 1, -2], [0, 1, -1]]
        let right: [SIMD3<Float>] = [[0.3, 0.001, -2], [0.3, 0.001, -1], [0.3, 1, -1], [0.3, 1, -2]]
        for corners in [left, right] {
            for triangle in [
                SurfaceTriangle(a: corners[0], b: corners[1], c: corners[2]),
                SurfaceTriangle(a: corners[0], b: corners[2], c: corners[3]),
            ] {
                for piece in triangle.split(spacing: 0.08) {
                    mesh.append(vertices: [piece.a, piece.b, piece.c], indices: [0, 1, 2], classifications: [1])
                }
            }
        }
        var map = SurfelMap()
        map.setMesh(mesh)
        return map
    }

    @Test func surfelsWithoutRoomInFrontAreConfined() {
        let map = alcove()
        var open = SurfelMap()
        open.setMesh(CoverageFixtures.wallMesh())

        #expect(map.confined.count == map.surfels.count)
        #expect(open.confined.isEmpty)
    }

    @Test func aConfinedSurfelIsDoneWhenSharpEnough() {
        var views = SurfelViews()
        views.add(CoverageFixtures.view(degrees: -40), millimetresPerPixel: 2, greenMillimetresPerPixel: 1)
        #expect(views.status(facesDown: false, greenMillimetresPerPixel: 1, isConfined: true) == .yellow)
        views.add(CoverageFixtures.view(degrees: -40), millimetresPerPixel: 0.8, greenMillimetresPerPixel: 1)
        #expect(views.status(facesDown: false, greenMillimetresPerPixel: 1, isConfined: true) == .green)
        #expect(views.status(facesDown: false, greenMillimetresPerPixel: 1, isConfined: false) == .orange)
        #expect(HintNeed(views: views, facesDown: false, greenMillimetresPerPixel: 1, isConfined: true) == nil)
    }
}
