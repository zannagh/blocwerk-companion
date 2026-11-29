import Foundation
import Testing
@testable import Blocwerk

struct VolumeCalculatorTests {
    @Test func aSquarePyramidHasFourFacesAndABase() throws {
        let result = try VolumeCalculator.pyramid(sides: 4, baseEdge: 200, height: 150, thickness: 18)
        #expect(result.pieces.filter { $0.name.hasPrefix("Face") }.count == 4)
        #expect(result.pieces.filter { $0.name == "Base" }.count == 1)
        #expect(abs(result.apothem - 100) < 1e-9)
        #expect(abs(result.slantHeight - (150 * 150 + 100 * 100).squareRoot()) < 1e-9)
        #expect(abs(result.baseBevelAngle - GeometryMath.degrees(atan2(150, 100))) < 1e-9)
        // The two saw angles of a mitre are complementary to the dihedral.
        #expect(abs(result.miterAngle - (180 - result.dihedralAngle) / 2) < 1e-9)
        #expect(result.baseVertices.count == 4)
    }

    @Test func theBaseEdgeShrinksByTheWoodThickness() throws {
        let thin = try VolumeCalculator.pyramid(sides: 4, baseEdge: 200, height: 150, thickness: 1)
        let thick = try VolumeCalculator.pyramid(sides: 4, baseEdge: 200, height: 150, thickness: 18)
        let thinBase = try #require(thin.pieces.first { $0.name == "Face 1" }).lengths[0]
        let thickBase = try #require(thick.pieces.first { $0.name == "Face 1" }).lengths[0]
        #expect(thickBase < thinBase)
        #expect(abs(thickBase - (200 - 2 * 18 / tan(atan2(150, 100)))) < 1e-9)
    }

    @Test func aPyramidByAngleIsTheSamePyramidAsByDimensions() throws {
        let byAngle = try VolumeCalculator.pyramid(sides: 4, faceAngle: 30, edgeLength: 300, thickness: 18)
        let height = 300 * sin(GeometryMath.radians(30))
        let halfBase = 300 * cos(GeometryMath.radians(30))
        let direct = try VolumeCalculator.pyramid(
            sides: 4, baseEdge: 2 * halfBase * tan(.pi / 4), height: height, thickness: 18)
        #expect(byAngle == direct)
    }

    @Test func aDiamondHasEightFacesAndABottomTip() throws {
        let result = try VolumeCalculator.diamond(width: 300, length: 400, tipHeight: 100, thickness: 18)
        #expect(result.pieces.count == 8)
        #expect(result.pieces.filter { $0.name.hasSuffix("(top)") }.count == 4)
        #expect(result.bottomApex == CutPoint3(x: 0, y: -100, z: 0))
        #expect(result.baseVertices.count == 4)
    }

    @Test func aRoofHasTwoLongFacesTwoHipEndsAndABase() throws {
        let result = try VolumeCalculator.roof(baseLength: 1000, baseWidth: 600, ridgeLength: 400, height: 300, thickness: 18)
        #expect(result.pieces.filter { $0.name == "Long face" }.count == 2)
        #expect(result.pieces.filter { $0.name == "Hip end" }.count == 2)
        #expect(result.pieces.filter { $0.name == "Base" }.count == 1)
        let ridge = try #require(result.ridgeVertices)
        #expect(ridge.count == 2)
        #expect(abs(abs(ridge[1].x - ridge[0].x) - 400) < 1e-3)
        #expect(abs(ridge[0].y - 300) < 1e-3 && abs(ridge[1].y - 300) < 1e-3)
    }

    @Test func aLongerRidgeSteepensTheHipEnds() throws {
        let short = try VolumeCalculator.roof(baseLength: 1000, baseWidth: 600, ridgeLength: 200, height: 300, thickness: 18)
        let long = try VolumeCalculator.roof(baseLength: 1000, baseWidth: 600, ridgeLength: 800, height: 300, thickness: 18)
        let shortBevel = try #require(short.pieces.first { $0.name == "Hip end" }).bevels[0]
        let longBevel = try #require(long.pieces.first { $0.name == "Hip end" }).bevels[0]
        #expect(longBevel < shortBevel)
    }

    @Test(arguments: [(1000.0, 600.0, 0.0, 300.0), (1000, 600, 1200, 300)])
    func aRidgeOutsideTheBaseIsRefused(length: Double, width: Double, ridge: Double, height: Double) {
        #expect(throws: CalculatorError("Ridge length must be greater than 0 and no longer than the base length.")) {
            try VolumeCalculator.roof(baseLength: length, baseWidth: width, ridgeLength: ridge, height: height, thickness: 18)
        }
    }

    @Test func refusalsCarryTheWebsSentences() {
        #expect(throws: CalculatorError("Side count must be between 3 and 8.")) {
            try VolumeCalculator.pyramid(sides: 9, baseEdge: 200, height: 150, thickness: 18)
        }
        #expect(throws: CalculatorError("All dimensions must be positive.")) {
            try VolumeCalculator.pyramid(sides: 4, baseEdge: 0, height: 150, thickness: 18)
        }
        #expect(throws: CalculatorError("Invalid dimensions.")) {
            try VolumeCalculator.pyramid(sides: 4, faceAngle: 90, edgeLength: 300, thickness: 18)
        }
    }

    @Test func theIsometricProjectionPutsTheApexAboveTheOrigin() {
        let origin = VolumeCalculator.project(CutPoint3(x: 0, y: 0, z: 0))
        let apex = VolumeCalculator.project(CutPoint3(x: 0, y: 100, z: 0))
        #expect(origin == CutPoint2(x: 0, y: 0))
        #expect(apex == CutPoint2(x: 0, y: -100))
    }
}
