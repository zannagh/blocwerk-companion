#if DEBUG
import Foundation

/// What a replay found: the final coverage and how often each hint showed.
struct ReplayResult {
    var frameCount = 0
    /// Frames on which each kind of hint showed.
    var hintFrames: [String: Int] = [:]
    /// Frames whose first (primary) hint was each kind.
    var primaryFrames: [String: Int] = [:]
    var slowerFrames = 0
    /// Frames per hinted place and need, as "place: need" without numbers.
    var targetFrames: [String: Int] = [:]
    /// How often the hinted part of the wall changed.
    var targetSwitches = 0
    var summary = CoverageSummary()
    /// The session after the last frame, to look into.
    var session: CoverageSession?
    /// Green share over time, one value a minute.
    var greenByMinute: [Float] = []
    /// Seconds into the replay at which each stage began (the far pass at 0), and when all four
    /// were done.
    var stageStarts: [ScanStage: TimeInterval] = [:]
    var completedAt: TimeInterval?
    /// The main surfaces' sharp and green shares, one value a minute.
    var mainByMinute: [(sharp: Float, green: Float)] = []

    private var start: TimeInterval?
    private var lastTarget: HintTarget?

    var slowerShare: Float {
        frameCount > 0 ? Float(slowerFrames) / Float(frameCount) : 0
    }

    mutating func note(_ update: CoverageUpdate, at time: TimeInterval) {
        frameCount += 1
        let begin = start ?? time
        start = begin
        if Int((time - begin) / 60) >= greenByMinute.count {
            greenByMinute.append(update.display.summary.greenFraction)
        }
        noteStage(update.display, at: time - begin)
        if update.isMovingTooFast {
            slowerFrames += 1
        }
        for hint in update.hints {
            hintFrames[Self.kind(of: hint), default: 0] += 1
        }
        if let first = update.hints.first {
            primaryFrames[Self.kind(of: first), default: 0] += 1
        }
        if case .stall(let advice) = update.hints.first {
            targetFrames["stall: " + advice.text, default: 0] += 1
        }
        if case .target(let place, let need, _) = update.hints.first {
            let needText = need.text.components(separatedBy: " (").first ?? need.text
            targetFrames["\(place.text): \(needText)", default: 0] += 1
        }
        if let target = update.target, let last = lastTarget,
           target.segment != last.segment || target.need != last.need {
            targetSwitches += 1
        }
        lastTarget = update.target ?? lastTarget
    }

    private mutating func noteStage(_ display: CoverageDisplay, at seconds: TimeInterval) {
        let stage = display.stage
        if stageStarts[stage.stage] == nil {
            stageStarts[stage.stage] = seconds
        }
        if stage.isComplete, completedAt == nil {
            completedAt = seconds
        }
        if Int(seconds / 60) >= mainByMinute.count {
            mainByMinute.append((display.summary.mainSharpShare, display.summary.mainGreenShare))
        }
    }

    mutating func finish(_ session: CoverageSession) {
        summary = session.map.summary
        self.session = session
    }

    static func kind(of hint: CaptureHint) -> String {
        String(describing: hint).components(separatedBy: "(").first ?? "\(hint)"
    }
}
#endif
