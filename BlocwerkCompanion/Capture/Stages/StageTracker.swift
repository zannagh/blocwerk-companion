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
    /// The strips and the special areas also end when their measure stops rising.
    private var plateau = StagePlateau()
    /// Filming time the latest frame adds; none on the first frame after a pause.
    private var frameSeconds: TimeInterval = 0

    var stage: ScanStage {
        status.stage
    }

    mutating func update(_ input: StageInput) {
        start = start ?? input.cameraPosition
        let seconds = lastTime.map { min(max(input.timestamp - $0, 0), 0.5) } ?? 0
        lastTime = input.timestamp
        frameSeconds = seconds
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
        case .closeStrips: updateStrips(input)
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

    private mutating func updateStrips(_ input: StageInput) {
        if !status.stripsFromTheSide {
            let share = input.summary.mainSharpShare
            status.progress = min(share / StageGoals.sharpShare, 1) / 2
            if share >= StageGoals.sharpShare {
                status.stripsFromTheSide = true
                plateau.reset()
            } else if isFlat(share) {
                status.stripsFromTheSide = true
                status.movedOnAt = input.timestamp
                plateau.reset()
            }
            return
        }
        let green = input.summary.mainGreenShare
        status.progress = 0.5 + min(green / StageGoals.stripsGreenShare, 1) / 2
        if green >= StageGoals.stripsGreenShare {
            advance()
        } else if isFlat(green) {
            advance(movedOnAt: input.timestamp)
        }
    }

    /// The measure has not risen for `plateauSeconds` and is past `plateauFloor`.
    private mutating func isFlat(_ value: Float, floor: Float = StageGoals.plateauFloor) -> Bool {
        plateau.note(value, seconds: frameSeconds) >= StageGoals.plateauSeconds && value >= floor
    }

    private mutating func updateSpecial(_ input: StageInput) {
        let initial = max(specialAreaAtStart ?? input.specialWeakArea, 1e-3)
        specialAreaAtStart = initial
        status.progress = min(max(1 - input.specialWeakArea / initial, 0), 1)
        if input.specialWeakArea < StageGoals.specialWeakArea
            || input.summary.greenFraction >= StageGoals.specialGreenShare {
            advance()
        } else if isFlat(status.progress + input.summary.greenFraction, floor: 0) {
            advance(movedOnAt: input.timestamp)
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

    /// - Parameter movedOnAt: set when a plateau ended the stage, for the "next" hint.
    private mutating func advance(movedOnAt: TimeInterval? = nil) {
        farSeconds = 0
        specialAreaAtStart = nil
        plateau.reset()
        status.movedOnAt = movedOnAt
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
