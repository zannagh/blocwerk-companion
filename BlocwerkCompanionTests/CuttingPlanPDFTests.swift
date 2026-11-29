import Foundation
import PDFKit
import Testing
@testable import Blocwerk

@MainActor
struct CuttingPlanPDFTests {
    private func pyramid() throws -> CuttingPlanContent {
        let result = try VolumeCalculator.pyramid(sides: 4, baseEdge: 200, height: 150, thickness: 18)
        return CuttingPlanContent.volume(result, title: "Pyramid Volume", thickness: 18)
    }

    @Test func aPlanHasAFrontPageAndOneSheetPerDistinctPiece() throws {
        let content = try pyramid()
        // Four equal faces and a base: two distinct pieces, five to cut.
        #expect(content.pieces.map(\.count) == [4, 1])
        #expect(content.pieceCount == 5)
        let document = try #require(PDFDocument(data: CuttingPlanPDF.data(for: content)))
        #expect(document.pageCount == 3)
    }

    @Test func theSheetsAreA4Landscape() throws {
        let document = try #require(PDFDocument(data: CuttingPlanPDF.data(for: try pyramid())))
        let bounds = try #require(document.page(at: 0)).bounds(for: .mediaBox)
        #expect(bounds.width == 842 && bounds.height == 595)
    }

    @Test func theSheetsCarryTheNumbers() throws {
        let content = try pyramid()
        let document = try #require(PDFDocument(data: CuttingPlanPDF.data(for: content)))
        let front = try #require(document.page(at: 0)?.string)
        #expect(front.contains("Pyramid Volume"))
        #expect(front.contains("Key dimensions"))
        #expect(front.contains("Face 1"))
        let sheet = try #require(document.page(at: 1)?.string)
        #expect(sheet.contains("Wood thickness 18.0 mm"))
        #expect(sheet.contains("Sheet 2/3"))
        #expect(sheet.contains("Edge 1"))
    }

    @Test func aWedgePlanNamesItsAngles() throws {
        let result = try WedgeCalculator.calculate(wall: 45, target: 90, faceWidth: 300, faceHeight: 400, thickness: 18, lower: 30)
        let content = CuttingPlanContent.wedge(result, wallAngle: 45, thickness: 18)
        #expect(content.fileName == "angle-change-wedge-cutting-plan.pdf")
        let document = try #require(PDFDocument(data: CuttingPlanPDF.data(for: content)))
        // Face, Lower portion and the two end panels as one: three sheets and a front page.
        #expect(document.pageCount == 4)
        #expect(try #require(document.page(at: 1)?.string).contains("angle"))
    }

    @Test func theFileIsNamedAsOnTheWeb() {
        #expect(CuttingPlanContent.fileName("Hip Roof Volume") == "hip-roof-volume-cutting-plan.pdf")
        #expect(CuttingPlanContent.fileName("Diamond Volume") == "diamond-volume-cutting-plan.pdf")
    }

    @Test func theSummaryIsWhatTheTilesShow() throws {
        let result = try VolumeCalculator.pyramid(sides: 4, baseEdge: 200, height: 150, thickness: 18)
        #expect(result.summary.map(\.label) == ["Dihedral Angle", "Miter Angle", "Base Bevel", "Slant Height"])
        #expect(result.summary.last?.value == "180.3 mm")
    }

    @Test func theModelsRememberTheThicknessTheResultWasMadeWith() {
        let volume = VolumeCalculatorModel()
        volume.thickness = "21"
        volume.calculate()
        #expect(volume.resultThickness == 21)
        let wedge = WedgeCalculatorModel()
        wedge.thickness = "15"
        wedge.calculate()
        #expect(wedge.resultThickness == 15)
    }
}
