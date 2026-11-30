import Foundation

/// Notices when a stage's own measure (sharp share, green share) stops rising: filming more
/// there adds nothing. Scan 2's strips crept from 52 % to 74 % green over the last ten minutes
/// and never reached the 75 % goal, so the special areas and the closing pass never came.
struct StagePlateau: Equatable, Sendable {
    private var best: Float?
    private var flatSeconds: TimeInterval = 0

    /// - Parameter seconds: filming time since the last frame (none across a pause).
    /// - Returns: filming seconds since the measure last rose by `StageGoals.plateauGain`.
    mutating func note(_ value: Float, seconds: TimeInterval) -> TimeInterval {
        if best == nil || value >= (best ?? 0) + StageGoals.plateauGain {
            best = value
            flatSeconds = 0
        } else {
            flatSeconds += seconds
        }
        return flatSeconds
    }

    mutating func reset() {
        self = StagePlateau()
    }
}
