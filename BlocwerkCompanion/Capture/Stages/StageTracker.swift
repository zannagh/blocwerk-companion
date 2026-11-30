import Foundation
import simd

/// Moves the scan through its four stages: each advances when its goal is met
/// (`StageGoals`), or when the climber skips it. Pure; `CoverageSession` feeds it every frame
/// while recording.
struct StageTracker: Equatable, Sendable {
    private(set) var status = StageStatus()
    /// Where the scan started (the first recorded camera position): the closing pass ends here.
    private(set) var start: SIMD3<Float>?
    private var activity = MappingActivity()
    private var lastTime: TimeInterval?
    /// Seconds filmed from far in the current stage.
    private var farSeconds: TimeInterval = 0
    /// Weak special area when that stage began, for its progress.
    private var specialAreaAtStart: Float?

    var stage: ScanStage {
        status.stage
    }

    mutating func update(_ input: StageInput) {
        start = start ?? input.cameraPosition
        let seconds = lastTime.map { min(max(input.timestamp - $0, 0), 0.5) } ?? 0
        lastTime = input.timestamp
        if let distance = input.distance, distance >= StageGoals.farFrom {
            farSeconds += seconds
        }
        activity.note(area: input.summary.totalArea, at: input.timestamp)
        status.mappedArea = activity.area
        status.isMapping = activity.isMapping(at: input.timestamp)
        guard !status.isComplete else {
            return
        }
        switch status.stage {
        case .farPass: updateFarPass(at: input.timestamp)
        case .closeStrips: updateStrips(input.summary)
        case .specialAreas: updateSpecial(input)
        case .closingPass: updateClosing(input)
        }
    }

    /// Goes on to the next stage; the last one counts as done.
    mutating func skip() {
        advance()
    }

    /// Takes the time since the last frame out, so a pause is not counted as filming.
    mutating func pause() {
        lastTime = nil
    }

    private mutating func updateFarPass(at time: TimeInterval) {
        status.progress = Float(min(farSeconds / StageGoals.farSeconds, 1))
        let settled = activity.growth(over: StageGoals.growthWindow, at: time).map { $0 < StageGoals.settledGrowth } ?? false
        if farSeconds >= StageGoals.longestFarSeconds || (farSeconds >= StageGoals.farSeconds && settled) {
            advance()
        }
    }

    private mutating func updateStrips(_ summary: CoverageSummary) {
        if !status.stripsFromTheSide {
            let share = summary.mainSharpShare
            status.progress = min(share / StageGoals.sharpShare, 1) / 2
            status.stripsFromTheSide = share >= StageGoals.sharpShare
            return
        }
        let green = summary.mainGreenShare
        status.progress = 0.5 + min(green / StageGoals.stripsGreenShare, 1) / 2
        if green >= StageGoals.stripsGreenShare {
            advance()
        }
    }

    private mutating func updateSpecial(_ input: StageInput) {
        let initial = max(specialAreaAtStart ?? input.specialWeakArea, 1e-3)
        specialAreaAtStart = initial
        status.progress = min(max(1 - input.specialWeakArea / initial, 0), 1)
        if input.specialWeakArea < StageGoals.specialWeakArea
            || input.summary.greenFraction >= StageGoals.specialGreenShare {
            advance()
        }
    }

    private mutating func updateClosing(_ input: StageInput) {
        let far = Float(min(farSeconds / StageGoals.closingSeconds, 1))
        let home = isNearStart(input.cameraPosition)
        status.progress = far * 0.9 + (home && far >= 1 ? 0.1 : 0)
        if far >= 1, home {
            advance()
        }
    }

    /// Within `StageGoals.startRadius` of the start, along the floor.
    func isNearStart(_ position: SIMD3<Float>) -> Bool {
        guard let start else {
            return false
        }
        return simd_distance(SIMD2(position.x, position.z), SIMD2(start.x, start.z)) <= StageGoals.startRadius
    }

    private mutating func advance() {
        farSeconds = 0
        specialAreaAtStart = nil
        guard let next = status.stage.next else {
            status.isComplete = true
            status.progress = 1
            return
        }
        status.stage = next
        status.progress = 0
        status.stripsFromTheSide = false
    }
}
