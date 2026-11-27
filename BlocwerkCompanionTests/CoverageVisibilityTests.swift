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

    @Test func depthMapHidesPointsBehindSomethingAndLowConfidence() {
        let visibility = DepthMapVisibility(
            depth: [2, 1, 2, 0], confidence: [2, 2, 0, 2], width: 2, height: 2,
            imageWidth: 640, imageHeight: 480)
        func seen(_ x: Float, _ y: Float) -> Bool {
            visibility.isVisible(ProjectedPoint(pixel: [x, y], depth: 2))
        }

        #expect(seen(10, 10))
        #expect(!seen(400, 10))
        #expect(!seen(10, 300))
        #expect(!seen(400, 300))
    }
}
