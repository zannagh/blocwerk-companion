import Foundation
import simd
import Testing
@testable import Blocwerk

/// Which surface of the computed points is the wall behind the hold. Made-up geometry, in metres.
struct HoldScanWallTests {
    private static let width: Float = 0.25

    /// Points on a flat piece parallel to the wall, a few tenths of a millimetre rough.
    private static func flat(
        _ count: Int, x: ClosedRange<Float>, y: ClosedRange<Float>, z: Float, seed: UInt64, lean: Float = 0
    ) -> [SIMD3<Float>] {
        var random = SeededGenerator(state: seed)
        return (0..<count).map { _ in
            let place = SIMD2(Float.random(in: x, using: &random), Float.random(in: y, using: &random))
            return SIMD3(place.x, place.y, z + lean * place.x + .random(in: -0.0004...0.0004, using: &random))
        }
    }

    /// A rounded hold in the middle, 4 cm high.
    private static func hold(on z: Float) -> [SIMD3<Float>] {
        var random = SeededGenerator(state: 3)
        return (0..<700).map { _ in
            let turn = Float.random(in: 0...(2 * .pi), using: &random)
            let out = Float.random(in: 0...1, using: &random).squareRoot()
            return SIMD3(0.07 * out * cos(turn), 0.07 * out * sin(turn), z + 0.04 * (1 - out * out).squareRoot())
        }
    }

    private static func marked(at z: Float) -> HoldBox {
        HoldBox(plane: HoldPlane(point: [0, 0, z], normal: [0, 0, 1]), around: [0, 0, z], width: width)
    }

    private static func wallHeight(in points: [SIMD3<Float>], sensor: Float) -> Float? {
        ModelWall.find(in: points, marked: marked(at: sensor)).map { $0.facing([0, 0, 1]).height(of: .zero) * -1 }
    }

    @Test(arguments: [Float(-0.034), -0.029, -0.005, 0, 0.03])
    func theWallIsFoundWhenTheSensorWasThreeCentimetresOff(sensor: Float) throws {
        let wall = Self.flat(500, x: -0.2...0.2, y: -0.2...0.2, z: 0, seed: 1)

        let height = try #require(Self.wallHeight(in: wall + Self.hold(on: 0), sensor: sensor))

        #expect(abs(height) < 0.001)
    }

    @Test func aWallFurtherAwayThanFiveCentimetresIsNotBelieved() {
        let wall = Self.flat(500, x: -0.2...0.2, y: -0.2...0.2, z: 0, seed: 1)

        #expect(Self.wallHeight(in: wall, sensor: -0.06) == nil)
    }

    /// The face is larger than the wall left round it and has many more points, but the wall shows behind it.
    @Test func aBigFlatHoldIsNotTheWall() throws {
        let face = Self.flat(1500, x: -0.11...0.11, y: -0.11...0.11, z: 0.03, seed: 2)
        let wall = Self.flat(200, x: -0.18...(-0.115), y: -0.18...0.18, z: 0, seed: 1)
            + Self.flat(200, x: 0.115...0.18, y: -0.18...0.18, z: 0, seed: 4)

        let height = try #require(Self.wallHeight(in: face + wall, sensor: 0.02))

        #expect(abs(height) < 0.001)
    }

    @Test func aVolumeOrANeighboursFaceIsNotTheWall() throws {
        let volume = Self.flat(1500, x: 0.02...0.18, y: -0.18...0.18, z: 0.045, seed: 2)
        let wall = Self.flat(200, x: -0.18...0.0, y: -0.18...0.18, z: 0, seed: 1)

        let height = try #require(Self.wallHeight(in: volume + wall, sensor: 0.03))

        #expect(abs(height) < 0.001)
    }

    /// Only the slanting side of a volume is near the sensor's plane: no wall rather than a wrong one.
    @Test func aSurfaceThatIsNotParallelIsNotTheWall() {
        let side = Self.flat(900, x: -0.15...0.15, y: -0.15...0.15, z: 0, seed: 2, lean: 0.5)

        #expect(Self.wallHeight(in: side, sensor: 0) == nil)
    }

    /// A few stray points behind the wall, as every computation has them.
    @Test func strayPointsBehindTheWallDoNotHideIt() throws {
        var random = SeededGenerator(state: 9)
        let wall = Self.flat(500, x: -0.2...0.2, y: -0.2...0.2, z: 0, seed: 1)
        let stray = (0..<12).map { _ in
            SIMD3<Float>.random(in: -0.1...0.1, using: &random) * [1, 1, 0]
                + [0, 0, .random(in: -0.08...(-0.01), using: &random)]
        }

        let height = try #require(Self.wallHeight(in: wall + stray + Self.hold(on: 0), sensor: -0.03))

        #expect(abs(height) < 0.001)
    }

    @Test(arguments: [(Float(-0.034), Float(0.034)), (-0.01, nil)])
    func thePlacementSaysHowFarOffTheSensorWas(sensor: Float, offset: Float?) throws {
        let places = (0..<12).map { index in
            let turn = Float(index) * 0.9
            return SIMD3(0.3 * cos(turn), 0.3 * sin(turn), 0.3 + 0.02 * Float(index))
        }
        var known: [Int: simd_float4x4] = [:]
        var computed: [Int: SIMD3<Float>] = [:]
        for (number, place) in places.enumerated() {
            var pose = matrix_identity_float4x4
            pose.columns.3 = SIMD4(place, 1)
            known[number] = pose
            computed[number] = place
        }
        let points = Self.flat(500, x: -0.2...0.2, y: -0.2...0.2, z: 0, seed: 1) + Self.hold(on: 0)

        let placement = try HoldPlacement.find(
            known: known, computed: computed, points: points, marked: Self.marked(at: sensor))

        #expect(abs(placement.box.centre.z) < 0.001)
        #expect((placement.wallOffset == nil) == (offset == nil))
        #expect(abs((placement.wallOffset ?? 0) - (offset ?? 0)) < 0.001)
    }
}
