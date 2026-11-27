import Testing
import simd
@testable import Blocwerk

struct WallBoxTests {
    /// The climber stands at the origin; the wall runs along x at z = -2.
    private let camera = SIMD3<Float>(0, 1.5, 0)

    private func ray(to point: SIMD3<Float>) -> Ray {
        Ray(origin: camera, direction: simd_normalize(point - camera))
    }

    private func tap(_ builder: inout WallBoxBuilder, _ point: SIMD3<Float>?) -> Bool {
        builder.tap(hit: point, ray: ray(to: point ?? [0, 3, -2]), camera: camera)
    }

    @Test func threeTapsMakeABoxFacingTheClimber() throws {
        var builder = WallBoxBuilder()
        #expect(tap(&builder, [-2, 0, -2]))
        #expect(tap(&builder, [2, 0.02, -2]))
        #expect(builder.step == .top)
        #expect(tap(&builder, [0.5, 3, -2]))

        let box = try #require(builder.box)
        #expect(builder.step == .done)
        #expect(abs(box.width - 4) < 1e-4)
        #expect(abs(box.height - 2.99) < 1e-3)
        #expect(simd_distance(box.normal, [0, 0, 1]) < 1e-5)
        #expect(simd_distance(box.right, [1, 0, 0]) < 1e-5)
    }

    @Test func floorEndsTappedRightToLeftAreSwapped() throws {
        var builder = WallBoxBuilder()
        _ = tap(&builder, [2, 0, -2])
        _ = tap(&builder, [-2, 0, -2])
        _ = tap(&builder, [0, 2.5, -2])

        let box = try #require(builder.box)
        #expect(box.floorStart.x == -2)
        #expect(box.local(camera).z > 0)
    }

    @Test func refusesMissingHitsShortWallsAndImplausibleHeights() {
        var builder = WallBoxBuilder()
        #expect(!tap(&builder, nil))
        #expect(builder.problem != nil)
        _ = tap(&builder, [0, 0, -2])
        #expect(!tap(&builder, [0.2, 0, -2]))
        _ = tap(&builder, [3, 0, -2])
        // Aiming at the floor meets the wall plane below the floor.
        let aimedDown = builder.tap(hit: nil, ray: Ray(origin: camera, direction: [0, -1, -0.1]), camera: camera)
        #expect(!aimedDown)
        #expect(builder.box == nil)
    }

    @Test func adjustmentsAreClamped() throws {
        var builder = WallBoxBuilder()
        builder.use(WallBox(floorStart: [0, 0, 0], floorEnd: [3, 0, 0], height: 3))
        builder.setHeight(20)
        builder.setFront(0)

        let box = try #require(builder.box)
        #expect(box.height == WallBoxBuilder.heightRange.upperBound)
        #expect(box.front == WallBoxBuilder.frontRange.lowerBound)
        builder.reset()
        #expect(builder.step == .floorStart)
    }

    @Test func localAndWorldCoordinatesRoundTrip() {
        let box = WallBox(floorStart: [1, 0, 1], floorEnd: [4, 0.1, 5], height: 3)
        let point = SIMD3<Float>(2.5, 1.2, 2.7)

        #expect(simd_distance(box.world(box.local(point)), point) < 1e-5)
        #expect(abs(box.width - 5) < 1e-4)
        #expect(box.contains(box.world([1, 1, 0.5])))
        #expect(!box.contains(box.world([1, 1, 2])))
        #expect(!box.contains(box.world([-0.1, 1, 0])))
        #expect(simd_distance(box.top, box.origin + [0, 3, 0]) < 1e-5)
    }

    @Test func recordsThreePointsForTheManifest() throws {
        let box = WallBox(floorStart: [-2, 0, -2], floorEnd: [2, 0, -2], height: 3, front: 1.2)
        let record = WallBoxRecord(box, worldFrame: 0)

        #expect(record.floorStart == [-2, 0, -2])
        #expect(record.top == [-2, 3, -2])
        #expect(record.normal == [0, 0, 1])
        #expect(try #require(record.box) == box)
    }
}
