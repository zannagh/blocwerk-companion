import Foundation
import Testing
@testable import Blocwerk

/// The worked examples of the web's `WedgeCalculatorTests`: a 45° wall stepped up to a vertical face.
struct WedgeCalculatorTests {
    @Test func aSimpleWedgeFoldsOntoTheWallByTheAngleDifference() throws {
        let result = try WedgeCalculator.calculate(wall: 45, target: 90, faceWidth: 300, faceHeight: 400, thickness: 18)
        #expect(abs(result.angleChange - 45) < 1e-3)
        #expect(result.faceToLowerFold == nil)
        // No lower portion is a horizontal return, which comes out exactly face-sized.
        #expect(abs(result.lowerPortionLength - 400) < 1e-2)
        let face = try #require(result.pieces.first { $0.name == "Face" })
        #expect(abs(face.bevels[0] - 45) < 1e-3)
        let side = try #require(result.pieces.first { $0.name.hasPrefix("Side") })
        #expect(side.quantity == 2)
    }

    @Test func aLowerPortionFoldsOntoTheFaceAtTheDifference() throws {
        let result = try WedgeCalculator.calculate(
            wall: 45, target: 90, faceWidth: 300, faceHeight: 400, thickness: 18, lower: 30)
        #expect(abs(try #require(result.faceToLowerFold) - 60) < 1e-3)
        #expect(abs(try #require(result.lowerToWallFold) - 15) < 1e-3)
        let expected = 400 * sin(GeometryMath.radians(45)) / sin(GeometryMath.radians(15))
        #expect(abs(result.lowerPortionLength - expected) < 1e-2)
        let face = try #require(result.pieces.first { $0.name == "Face" })
        #expect(abs(face.bevels[2] - 60) < 1e-3)
        let lower = try #require(result.pieces.first { $0.name == "Lower portion" })
        #expect(abs(lower.bevels[0] - 15) < 1e-3)
        #expect(abs(lower.bevels[2] - 60) < 1e-3)
    }

    @Test func theHorizontalReturnMatchesTheFaceForAnyHeight() throws {
        let result = try WedgeCalculator.calculate(wall: 45, target: 90, faceWidth: 300, faceHeight: 500, thickness: 18)
        #expect(abs(result.lowerPortionLength - 500) < 1e-2)
    }

    @Test func theOverallWidthAddsAnEndPanelEachSide() throws {
        let result = try WedgeCalculator.calculate(wall: 45, target: 90, faceWidth: 300, faceHeight: 400, thickness: 18)
        #expect(abs(result.overallWidth - 336) < 1e-3)
    }

    @Test func refusalsCarryTheWebsSentences() {
        #expect(throws: CalculatorError("Resulting face angle must differ from the wall angle.")) {
            try WedgeCalculator.calculate(wall: 45, target: 45, faceWidth: 300, faceHeight: 400, thickness: 18)
        }
        #expect(throws: CalculatorError("Face size and thickness must be positive.")) {
            try WedgeCalculator.calculate(wall: 45, target: 90, faceWidth: 0, faceHeight: 400, thickness: 18)
        }
        #expect(throws: CalculatorError("Wall angle must be between 0° and 180°.")) {
            try WedgeCalculator.calculate(wall: 180, target: 90, faceWidth: 300, faceHeight: 400, thickness: 18)
        }
        #expect(throws: CalculatorError("Lower portion angle must differ from the wall angle so it can fold back to it.")) {
            try WedgeCalculator.calculate(wall: 45, target: 90, faceWidth: 300, faceHeight: 400, thickness: 18, lower: 45)
        }
    }

    @Test(arguments: [(45.0, 90.0, 60.0), (45, 90, 50), (45, 30, 20)])
    func aFaceAndLowerPortionOnTheSameSideOfTheWallAreRefused(wall: Double, face: Double, lower: Double) {
        #expect(throws: CalculatorError.self) {
            try WedgeCalculator.calculate(wall: wall, target: face, faceWidth: 300, faceHeight: 400, thickness: 18, lower: lower)
        }
    }

    @Test func aFaceShallowerThanTheWallNeedsALowerPortionOnTheOtherSide() throws {
        let result = try WedgeCalculator.calculate(
            wall: 60, target: 30, faceWidth: 300, faceHeight: 400, thickness: 18, lower: 80)
        #expect(abs(result.angleChange - -30) < 1e-3)
        #expect(result.depth > 0)
    }
}
