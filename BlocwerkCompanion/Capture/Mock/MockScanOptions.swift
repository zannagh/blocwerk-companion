import Foundation

/// How the mock scan runs. Read from the app's defaults, so launch arguments such as
/// `-mockAutoRecord YES -mockHoldAt 0.6` script it for screenshots.
struct MockScanOptions: Equatable, Sendable {
    /// Starts recording shortly after the screen appears.
    var autoRecord = false
    /// Stops feeding frames once this share of the wall is green, keeping the screen as it is.
    var holdAt: Float?
    /// Finishes when the camera path ends.
    var autoFinish = false
    /// Opens the export sheet on the summary.
    var openExport = false
    /// Opens the recorder from the Wall scan tool at once.
    var opensRecorder = false
    /// Skips ahead to this stage (1–4) when recording starts.
    var stage: Int?
    /// Stops feeding frames after this many seconds of the path.
    var holdAfter: Double?
    /// 1 is real time; larger runs the path faster.
    var speed: Double = 1

    static func from(_ defaults: UserDefaults = .standard) -> MockScanOptions {
        var options = MockScanOptions()
        options.autoRecord = defaults.bool(forKey: "mockAutoRecord")
        let hold = defaults.double(forKey: "mockHoldAt")
        options.holdAt = hold > 0 ? Float(hold) : nil
        options.autoFinish = defaults.bool(forKey: "mockAutoFinish")
        options.openExport = defaults.bool(forKey: "mockOpenExport")
        options.opensRecorder = defaults.bool(forKey: "mockOpenRecorder")
        let stage = defaults.integer(forKey: "mockStage")
        options.stage = stage > 0 ? stage : nil
        let after = defaults.double(forKey: "mockHoldAfter")
        options.holdAfter = after > 0 ? after : nil
        let speed = defaults.double(forKey: "mockSpeed")
        options.speed = speed > 0 ? speed : 1
        return options
    }
}
