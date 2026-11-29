import Foundation
import Observation

/// The Volume Calculator's inputs (as typed), the chosen volume and the last result or refusal.
@MainActor
@Observable
final class VolumeCalculatorModel {
    var mode: VolumeMode = .pyramid {
        didSet {
            result = nil
            error = nil
        }
    }

    var sides = 4
    var thickness = "18"
    var baseEdge = "200"
    var height = "150"
    var faceAngle = "30"
    var edgeLength = "300"
    var diamondWidth = "300"
    var diamondLength = "400"
    var diamondHeight = "100"
    var roofLength = "1000"
    var roofWidth = "600"
    var roofRidge = "400"
    var roofHeight = "300"

    private(set) var result: VolumeResult?
    /// The wood thickness the result was calculated with (the plan's sheets name it).
    private(set) var resultThickness = 0.0
    private(set) var error: String?

    /// Title of the piece list and the PDF-less summary: what is being cut.
    var title: String {
        switch mode {
        case .diamond: "Diamond Volume"
        case .roof: "Hip Roof Volume"
        default: "Pyramid Volume"
        }
    }

    func calculate() {
        result = nil
        error = nil
        do {
            result = try compute()
            resultThickness = CalculatorNumber.parse(thickness) ?? 0
        } catch let refusal as CalculatorError {
            error = refusal.message
        } catch {
            self.error = "Check the numbers and try again."
        }
    }

    private func compute() throws -> VolumeResult {
        switch mode {
        case .pyramid:
            let v = try CalculatorNumber.all([baseEdge, height, thickness])
            return try VolumeCalculator.pyramid(sides: sides, baseEdge: v[0], height: v[1], thickness: v[2])
        case .byAngle:
            let v = try CalculatorNumber.all([faceAngle, edgeLength, thickness])
            return try VolumeCalculator.pyramid(sides: sides, faceAngle: v[0], edgeLength: v[1], thickness: v[2])
        case .diamond:
            let v = try CalculatorNumber.all([diamondWidth, diamondLength, diamondHeight, thickness])
            return try VolumeCalculator.diamond(width: v[0], length: v[1], tipHeight: v[2], thickness: v[3])
        case .roof:
            let v = try CalculatorNumber.all([roofLength, roofWidth, roofRidge, roofHeight, thickness])
            return try VolumeCalculator.roof(baseLength: v[0], baseWidth: v[1], ridgeLength: v[2], height: v[3], thickness: v[4])
        }
    }
}
