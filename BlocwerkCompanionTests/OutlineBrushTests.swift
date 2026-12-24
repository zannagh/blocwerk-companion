import CoreGraphics
import Foundation
import Testing
@testable import Blocwerk

/// The brush against the web editor's own results.
struct OutlineBrushTests {
    /// Flat lists: x, y of the outlines, x, y and radius of the stroke; left, top, right and bottom of the photo where
    /// that matters. No result: nothing sensible is left.
    private struct Pinned: Decodable {
        let name: String
        let outline: [Double]
        let stroke: [Double]
        let subtracts: Bool
        let frame: [Double]?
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
        #expect(cases.count == 24)
        for pinned in cases {
            let stroke = stride(from: 0, to: pinned.stroke.count - 2, by: 3).map {
                Self.dab(pinned.stroke[$0], pinned.stroke[$0 + 1], pinned.stroke[$0 + 2])
            }
            let frame = pinned.frame.map { CGRect(x: $0[0], y: $0[1], width: $0[2] - $0[0], height: $0[3] - $0[1]) }
            let result = OutlineBrush.apply(stroke, to: Self.points(pinned.outline), subtracts: pinned.subtracts, within: frame)?.outline
            #expect(result == pinned.result.map(Self.points), "\(pinned.name)")
        }
    }

    /// An old outline may reach beyond the photo: that it is cut off there is not the stroke's doing.
    @Test func whatLiesBeyondThePhotoIsNoChange() {
        let photo = CGRect(x: 20, y: 0, width: 500, height: 500)
        let beside = OutlineBrush.apply([Self.dab(300, 300, 10)], to: Self.square, subtracts: false, within: photo)
        // The line follows the grid's cells, here of 1.2 points: it ends up to half of one before the edge.
        let left = beside?.outline.map(\.x).min() ?? 0
        #expect(beside?.changed == false && (20...20.7).contains(left))
        #expect(OutlineBrush.apply([Self.dab(5, 50, 10)], to: Self.square, subtracts: false, within: photo)?.changed == false)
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
