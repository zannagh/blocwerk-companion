import CoreGraphics
import Foundation
import Testing
@testable import Blocwerk

/// The brush against the web editor's own results.
struct OutlineBrushTests {
    /// Flat lists: x, y of the outlines, x, y and radius of the stroke. No result: nothing sensible is left.
    private struct Pinned: Decodable {
        let name: String
        let outline: [Double]
        let stroke: [Double]
        let subtracts: Bool
        let result: [Double]?
    }

    private static let fixture = URL(filePath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent()
        .appending(path: "TestFixtures/brush-strokes.json")
    private static let square = [CGPoint(x: 0, y: 0), CGPoint(x: 100, y: 0), CGPoint(x: 100, y: 100), CGPoint(x: 0, y: 100)]

    private static func points(_ flat: [Double]) -> [CGPoint] {
        stride(from: 0, to: flat.count - 1, by: 2).map { CGPoint(x: flat[$0], y: flat[$0 + 1]) }
    }

    private static func dab(_ x: CGFloat, _ y: CGFloat, _ radius: CGFloat) -> OutlineRaster.Dab {
        OutlineRaster.Dab(center: CGPoint(x: x, y: y), radius: radius)
    }

    @Test func givesTheWebsNumbersExactly() throws {
        let cases = try JSONDecoder().decode([Pinned].self, from: Data(contentsOf: Self.fixture))
        #expect(cases.count == 12)
        for pinned in cases {
            let stroke = stride(from: 0, to: pinned.stroke.count - 2, by: 3).map {
                Self.dab(pinned.stroke[$0], pinned.stroke[$0 + 1], pinned.stroke[$0 + 2])
            }
            let result = OutlineBrush.apply(stroke, to: Self.points(pinned.outline), subtracts: pinned.subtracts)?.outline
            #expect(result == pinned.result.map(Self.points), "\(pinned.name)")
        }
    }

    @Test func saysWhetherTheStrokeDidAnything() {
        let cases: [(OutlineRaster.Dab, Bool, Bool)] = [
            (Self.dab(100, 50, 20), false, true), (Self.dab(300, 300, 10), false, false), (Self.dab(50, 50, 20), false, false),
            (Self.dab(100, 50, 20), true, true), (Self.dab(300, 300, 10), true, false), (Self.dab(50, 50, 20), true, false),
        ]
        for (dab, subtracts, changes) in cases {
            #expect(OutlineBrush.apply([dab], to: Self.square, subtracts: subtracts)?.changed == changes, "\(dab) \(subtracts)")
        }
    }
}
