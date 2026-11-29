import Foundation
import Observation

/// The Angle Change Wedge's inputs (as typed) and the last result or refusal.
@MainActor
@Observable
final class WedgeCalculatorModel {
    var wallAngle = "45"
    var targetAngle = "90"
    var faceWidth = "300"
    var faceHeight = "400"
    var thickness = "18"
    var usesLowerPortion = false
    var lowerAngle = "30"

    private(set) var result: WedgeResult?
    /// The wood thickness the result was calculated with.
    private(set) var resultThickness = 0.0
    /// The wall angle the result was calculated for (the side view turns by it).
    private(set) var resultWallAngle = 45.0
    private(set) var error: String?

    func calculate() {
        result = nil
        error = nil
        do {
            var texts = [wallAngle, targetAngle, faceWidth, faceHeight, thickness]
            if usesLowerPortion {
                texts.append(lowerAngle)
            }
            let v = try CalculatorNumber.all(texts)
            result = try WedgeCalculator.calculate(
                wall: v[0], target: v[1], faceWidth: v[2], faceHeight: v[3], thickness: v[4],
                lower: usesLowerPortion ? v[5] : nil)
            resultWallAngle = v[0]
            resultThickness = v[4]
        } catch let refusal as CalculatorError {
            error = refusal.message
        } catch {
            self.error = "Check the numbers and try again."
        }
    }
}
