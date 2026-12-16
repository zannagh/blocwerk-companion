import CoreGraphics
import Foundation
import Testing
@testable import Blocwerk

/// The front view of a proposed model: its maths on empty, degenerate, non-finite, very large and very small walls, and
/// what VoiceOver says about it.
@MainActor
struct ScanProposalOutlineTests {
    private static let size = CGSize(width: 300, height: 200)

    private func proposal(facets: [[[Double]]], unsure: [[[Double]]] = []) throws -> ScanModelProposal {
        func list(_ shapes: [[[Double]]], _ prefix: String) -> String {
            shapes.enumerated().map { index, corners in
                let xs = corners.map { $0[0] }
                let zs = corners.map { $0[1] }
                let width = (xs.max() ?? 0) - (xs.min() ?? 0)
                let height = (zs.max() ?? 0) - (zs.min() ?? 0)
                let points = corners.map { "[\($0[0]),\($0[1])]" }.joined(separator: ",")
                return #"{"id":"\#(prefix)\#(index)","name":"Surface","angleDeg":0,"widthMm":\#(width),"heightMm":\#(height),"frontMm":[\#(points)],"reason":null,"areaM2":null}"#
            }.joined(separator: ",")
        }
        let json = """
        {"scanId":"\(ScanProposalFixtures.scanId.uuidString)","jobId":"\(UUID().uuidString)","modelId":"\(UUID().uuidString)",
         "widthMm":1,"heightMm":1,"angleDeg":0,"facets":[\(list(facets, "f"))],"unsure":[\(list(unsure, "u"))],
         "edges":[],"warnings":[]}
        """
        return try JSONDecoder().decode(ScanModelProposal.self, from: Data(json.utf8))
    }

    private func rectangle(_ width: Double, _ height: Double, x: Double = 0, z: Double = 0) -> [[Double]] {
        [[x, z], [x + width, z], [x + width, z + height], [x, z + height]]
    }

    private func isFinite(_ point: CGPoint) -> Bool {
        point.x.isFinite && point.y.isFinite
    }

    @Test func anEmptyProposalHasNoBoxADefaultShapeAndAFiniteMapping() throws {
        let outline = ScanProposalOutline(proposal: try proposal(facets: []), kept: [])

        #expect(outline.points.isEmpty && ScanProposalOutline.box([]) == .zero && outline.aspect == 2)
        let place = ScanProposalOutline.placement([], in: Self.size)
        #expect(isFinite(place(.zero)))
    }

    @Test func aBrokenCornerPairIsDroppedAndAFacetOfTwoCornersIsNotDrawn() throws {
        #expect(ScanProposalOutline.point([1]) == nil && ScanProposalOutline.point([1, 2, 3]) == nil)
        #expect(ScanProposalOutline.point([.nan, 1]) == nil && ScanProposalOutline.point([1, .infinity]) == nil)
        #expect(ScanProposalOutline.point([-.infinity, 0]) == nil)
        #expect(ScanProposalOutline.point([1500, 2500]) == CGPoint(x: 1500, y: 2500))
        let outline = ScanProposalOutline(proposal: try proposal(facets: [[[100, 100], [200, 100]]]), kept: [])
        #expect(outline.points.count == 2 && outline.aspect == 2)
    }

    @Test func aDegenerateFacetOfOnePointOrAFlatLineStillMapsToFinitePoints() {
        for corners in [[CGPoint(x: 5, y: 5)], [CGPoint(x: 0, y: 7), CGPoint(x: 3000, y: 7)], [CGPoint(x: 4, y: 4), CGPoint(x: 4, y: 4)]] {
            let place = ScanProposalOutline.placement(corners, in: Self.size)
            #expect(corners.allSatisfy { isFinite(place($0)) })
        }
        let flat = ScanProposalOutline.box([CGPoint(x: 0, y: 7), CGPoint(x: 3000, y: 7)])
        #expect(flat.height == 0 && flat.width == 3000)
    }

    @Test func aFlatOrTallWallsShapeIsKeptWithinHalfAndThreeTimesAsWide() throws {
        let flat = ScanProposalOutline(proposal: try proposal(facets: [rectangle(30000, 100)]), kept: [])
        let tall = ScanProposalOutline(proposal: try proposal(facets: [rectangle(100, 30000)]), kept: [])
        let wall = ScanProposalOutline(proposal: try proposal(facets: [rectangle(3000, 2000)]), kept: [])

        #expect(flat.aspect == 3 && tall.aspect == 0.5 && wall.aspect == 1.5)
    }

    @Test func aWallIsPlacedInsideTheCanvasWithZUpAndOneScaleForBothAxes() {
        let corners = [CGPoint(x: 0, y: 0), CGPoint(x: 3000, y: 0), CGPoint(x: 3000, y: 2000), CGPoint(x: 0, y: 2000)]
        let place = ScanProposalOutline.placement(corners, in: Self.size)
        let bottomLeft = place(corners[0])
        let topRight = place(corners[2])

        #expect(bottomLeft.x >= 8 && topRight.x <= Self.size.width - 8)
        #expect(topRight.y >= 8 && bottomLeft.y <= Self.size.height - 8)
        #expect(topRight.y < bottomLeft.y, "z grows upwards")
        let scaleX = (topRight.x - bottomLeft.x) / 3000
        let scaleY = (bottomLeft.y - topRight.y) / 2000
        #expect(abs(scaleX - scaleY) < 1e-9)
    }

    @Test func veryLargeAndVerySmallWallsStayFiniteAndInsideTheCanvas() {
        for extent in [1e9, 1e-3] {
            let corners = [CGPoint(x: -extent, y: 0), CGPoint(x: extent, y: 0), CGPoint(x: extent, y: extent), CGPoint(x: -extent, y: extent)]
            let place = ScanProposalOutline.placement(corners, in: Self.size)
            for corner in corners {
                let mapped = place(corner)
                #expect(isFinite(mapped))
                #expect(mapped.x >= -0.001 && mapped.x <= Self.size.width + 0.001)
                #expect(mapped.y >= -0.001 && mapped.y <= Self.size.height + 0.001)
            }
        }
    }

    @Test func aNonFinitePointNeverReachesTheMapping() throws {
        // The decoder cannot carry NaN; the check lives in `point`, which every outline corner goes through.
        let corners = [[1.0, 1.0], [Double.nan, 4.0], [5.0, 5.0]].compactMap(ScanProposalOutline.point)
        #expect(corners == [CGPoint(x: 1, y: 1), CGPoint(x: 5, y: 5)])
        #expect(ScanProposalOutline.box(corners).width == 4)
    }

    @Test func voiceOverNamesTheUnsurePiecesAndWhetherEachIsKept() throws {
        let proposal = try proposal(facets: [rectangle(3000, 2000)], unsure: [rectangle(900, 2000, x: 3000), rectangle(3000, 500, z: 2000)])
        let none = ScanProposalOutline(proposal: proposal, kept: []).accessibilityText
        let one = ScanProposalOutline(proposal: proposal, kept: ["u1"]).accessibilityText

        #expect(none.contains("Unsure pieces: Piece 1, 0.90 × 2.00 m, not kept; Piece 2, 3.00 × 0.50 m, not kept."))
        #expect(one.contains("Piece 1, 0.90 × 2.00 m, not kept; Piece 2, 3.00 × 0.50 m, kept."))
    }

    @Test func voiceOverSaysNothingOfUnsurePiecesWhenThereAreNone() throws {
        let text = ScanProposalOutline(proposal: try proposal(facets: [rectangle(3000, 2000)]), kept: []).accessibilityText

        #expect(text == "Front view of the wall: Surface 3.00 × 2.00 m, vertical.")
        #expect(!text.contains("Unsure"))
    }
}
