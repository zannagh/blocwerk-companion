import Foundation
import Testing
@testable import Blocwerk

@MainActor
struct CalculatorModelTests {
    @Test func theVolumeModelCalculatesTheChosenVolume() {
        let model = VolumeCalculatorModel()
        model.calculate()
        #expect(model.result?.pieces.count == 5)
        model.mode = .roof
        #expect(model.result == nil && model.error == nil)
        model.calculate()
        #expect(model.result?.ridgeVertices != nil)
        model.mode = .diamond
        model.calculate()
        #expect(model.result?.pieces.count == 8)
    }

    @Test func aFieldThatIsNotANumberSaysSo() {
        let model = VolumeCalculatorModel()
        model.height = "tall"
        model.calculate()
        #expect(model.result == nil)
        #expect(model.error == "Enter a number in every field.")
    }

    @Test func aRefusalReachesTheScreenAsItIs() {
        let model = VolumeCalculatorModel()
        model.mode = .roof
        model.roofRidge = "2000"
        model.calculate()
        #expect(model.error == "Ridge length must be greater than 0 and no longer than the base length.")
    }

    @Test func aCommaIsADecimalPoint() throws {
        #expect(CalculatorNumber.parse("12,5") == 12.5)
        #expect(CalculatorNumber.parse(" 7 ") == 7)
        #expect(CalculatorNumber.parse("") == nil)
        #expect(throws: CalculatorError.self) { try CalculatorNumber.all(["1", "x"]) }
    }

    @Test func theWedgeModelOnlyReadsTheLowerAngleWhenItIsOn() {
        let model = WedgeCalculatorModel()
        model.lowerAngle = "abc"
        model.calculate()
        #expect(model.result != nil)
        #expect(model.result?.lowerPortionAngle == nil)
        model.usesLowerPortion = true
        model.calculate()
        #expect(model.error == "Enter a number in every field.")
        model.lowerAngle = "30"
        model.calculate()
        #expect(model.result?.lowerPortionAngle == 30)
        #expect(model.resultWallAngle == 45)
    }

    @Test func equalPiecesAreListedOnceWithTheirCount() throws {
        let result = try VolumeCalculator.pyramid(sides: 4, baseEdge: 200, height: 150, thickness: 18)
        let groups = PieceList.groups(result.pieces)
        #expect(groups.count == 2)
        #expect(groups[0].count == 4)
        #expect(groups[1].piece.name == "Base")
        let diamond = try VolumeCalculator.diamond(width: 300, length: 400, tipHeight: 100, thickness: 18)
        #expect(PieceList.groups(diamond.pieces).map(\.count) == [4, 4])
        let wedge = try WedgeCalculator.calculate(wall: 45, target: 90, faceWidth: 300, faceHeight: 400, thickness: 18)
        #expect(PieceList.groups(wedge.pieces).first { $0.piece.name.hasPrefix("Side") }?.count == 2)
    }
}
