import Foundation

/// When each stage's goal is met. Calibrated on the first real 15-minute recording
/// (`ScanReplay`); the climber can always skip ahead.
enum StageGoals {
    /// Frames aimed at the wall from at least this far, in metres, count as far.
    static let farFrom: Float = 2.0
    /// The far pass is done after this much far filming once the wall stops growing…
    static let farSeconds: TimeInterval = 60
    /// … the mapped area grew by less than this share over `growthWindow`…
    static let settledGrowth: Float = 0.05
    static let growthWindow: TimeInterval = 15
    /// … or after this much far filming in any case.
    static let longestFarSeconds: TimeInterval = 120
    /// The straight strips are done when this share of the main surfaces (wall and overhangs)
    /// has a close, steady view.
    static let sharpShare: Float = 0.75
    /// The strips from the side are done when this share of the main surfaces is green.
    static let stripsGreenShare: Float = 0.75
    /// The strips (each set) and the special areas also end when their measure has not risen by
    /// `plateauGain` for this long, in seconds: more filming there adds nothing. Calibrated on
    /// scan 2 (`ScanReplay`), whose strips never reached their goal in 22 minutes.
    static let plateauSeconds: TimeInterval = 60
    /// The "next" hint after a plateau shows this long, in seconds.
    static let movedOnHintSeconds: TimeInterval = 6
    /// One percentage point.
    static let plateauGain: Float = 0.01
    /// The strips move on at a plateau only past this share, so a slow start is not cut short.
    static let plateauFloor: Float = 0.5
    /// The special areas are done when less weak area than this is left on them, in m²…
    static let specialWeakArea: Float = 0.25
    /// … or when this share of the whole wall is green.
    static let specialGreenShare: Float = 0.9
    /// The closing pass needs this much far filming…
    static let closingSeconds: TimeInterval = 20
    /// … and has to end within this distance of where the scan started, in metres (horizontal).
    static let startRadius: Float = 1.0
}
