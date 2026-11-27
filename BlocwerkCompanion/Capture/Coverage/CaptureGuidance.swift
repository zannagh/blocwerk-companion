/// Turns a frame's numbers into the hints the climber sees (capture design, section 1).
enum CaptureGuidance {
    static let maximumBlurPixels: Float = 1.5
    static let minimumAmbientIntensity: Double = 250
    static let longestExposure: Double = 1.0 / 50
    /// The overhang hint waits until most of the rest is done.
    static let overhangHintFrom: Float = 0.4

    static func hints(for input: GuidanceInput) -> [CaptureHint] {
        var hints: [CaptureHint] = []
        if let distance = input.observation.medianDistance {
            if distance < CoverageRules.distance.lowerBound {
                hints.append(.stepBack)
            } else if distance > CoverageRules.distance.upperBound {
                hints.append(.moveCloser)
            }
        } else {
            hints.append(.pointAtWall)
        }
        if input.blurPixels > maximumBlurPixels {
            hints.append(.slower)
        }
        if let ambient = input.ambientIntensity, ambient < minimumAmbientIntensity {
            hints.append(.tooDark)
        }
        if input.exposureDuration > longestExposure {
            hints.append(.longExposure)
        }
        if input.summary.missingBelowCount > 0, input.summary.greenFraction >= overhangHintFrom {
            hints.append(.aimUpIntoOverhang)
        }
        return hints
    }
}
