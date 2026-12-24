import Foundation
import Testing
@testable import Blocwerk

/// The app's curve against the server's numbers, and the control points taken from an outline.
struct OutlineSplineTests {
    /// One pinned curve: flat dx, dy lists.
    private struct Pinned: Decodable {
        let name: String
        let input: [Double]
        let output: [Double]

        enum CodingKeys: String, CodingKey {
            case name = "Name"
            case input = "Input"
            case output = "Output"
        }
    }

    private static let fixture = URL(filePath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent()
        .appending(path: "TestFixtures/spline-densify.json")

    /// A square with 10 points on each side, more than may be control points.
    private static let ring: [DocumentPoint] = (0..<40).map { i in
        let along = Double(i % 10) * 0.002 - 0.01
        let sides = [(along, -0.01), (0.01, along), (-along, 0.01), (-0.01, -along)]
        return DocumentPoint(dx: sides[i / 10].0, dy: sides[i / 10].1)
    }

    private static func points(_ flat: [Double]) -> [DocumentPoint] {
        stride(from: 0, to: flat.count - 1, by: 2).map { DocumentPoint(dx: flat[$0], dy: flat[$0 + 1]) }
    }

    @Test func givesTheServersNumbersExactly() throws {
        let cases = try JSONDecoder().decode([Pinned].self, from: Data(contentsOf: Self.fixture))
        #expect(!cases.isEmpty)
        for pinned in cases {
            #expect(OutlineSpline.densify(Self.points(pinned.input)) == Self.points(pinned.output), "\(pinned.name)")
        }
    }

    @Test func aLongRingGetsFewControlPoints_AllFromTheRing() {
        let control = OutlineSpline.controlPoints(for: Self.ring)

        #expect(control.count >= 4)
        #expect(control.count <= OutlineSpline.maxControlPoints)
        #expect(control.allSatisfy(Self.ring.contains))
    }

    @Test func aShortOutlineIsItsOwnControlPoints() {
        let square = Self.points([0, 0, 0.01, 0, 0.01, 0.01, 0, 0.01])

        #expect(OutlineSpline.controlPoints(for: square) == square)
    }

    @Test func knowsItsOwnCurve_UntilOnePointMoved() {
        let control = OutlineSpline.controlPoints(for: Self.ring)
        var curve = OutlineSpline.densify(control)
        #expect(OutlineSpline.isCurve(curve, of: control))

        curve[5] = DocumentPoint(dx: curve[5].dx + 1e-3, dy: curve[5].dy)

        #expect(!OutlineSpline.isCurve(curve, of: control))
        #expect(!OutlineSpline.isCurve(Array(control.prefix(2)), of: Array(control.prefix(2))))
    }
}
