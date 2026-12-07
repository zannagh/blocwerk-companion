import CoreGraphics
import Testing
import simd
@testable import Blocwerk

@MainActor
struct ScanLensSceneTests {
    private let camera = ScanViewCamera(
        f: 1000, cx: 500, cy: 400, k1: 0, k2: 0, r: [1, 0, 0, 0, 1, 0, 0, 0, 1], t: [0, 0, 0], faces: nil)

    @Test func theSceneProjectsAsThePhotoSeesItUntilTilted() {
        let scene = ScanLensScene(), cam = camera
        scene.aim(cam, px: 500, py: 400, span: 200, spot: SIMD3(0, 0, 2000))
        let centre = scene.project(SIMD3(0, 0, 2000), size: 140)
        #expect(centre.map { abs($0.x - 70) < 1e-6 && abs($0.y - 70) < 1e-6 } == true)
        // 50 photo px right of the centre is a quarter of the 200 px span: three quarters across the lens.
        let right = scene.project(ScanLensMath.photoRay(cam, 550, 400).at(2000), size: 140)
        #expect(right.map { abs($0.x - 105) < 1e-6 } == true)
        scene.tilt(aroundUp: 0.5, aroundRight: 0)
        #expect(scene.project(SIMD3(0, 0, 2000), size: 140).map { abs($0.x - 70) < 1e-6 } == true)
        #expect(scene.project(SIMD3(200, 0, 2000), size: 140).map { abs($0.x - 105) > 1 } == true)
    }
}
