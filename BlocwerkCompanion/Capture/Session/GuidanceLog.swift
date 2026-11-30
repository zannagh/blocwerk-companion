import Foundation

/// What the climber was told, for the event log: a line whenever the stage, the hint or the
/// "Slower" ring changes. Without it a package says nothing about the guidance it was filmed
/// under. Pure; the controller feeds it every coverage update while recording.
struct GuidanceLog: Sendable {
    private var stage: ScanStage?
    private var stripsFromTheSide = false
    private var isComplete = false
    private var hint: String?
    private var isSlower = false

    /// The events this update adds, as (name, fields).
    mutating func changes(_ update: CoverageUpdate) -> [(String, [String: Any])] {
        var events: [(String, [String: Any])] = []
        let status = update.display.stage
        if status.stage != stage || status.stripsFromTheSide != stripsFromTheSide || status.isComplete != isComplete {
            stage = status.stage
            stripsFromTheSide = status.stripsFromTheSide
            isComplete = status.isComplete
            events.append(("stage", [
                "stage": "\(status.stage)", "fromTheSide": status.stripsFromTheSide, "complete": status.isComplete,
                "green": Double(update.display.summary.greenFraction),
            ]))
        }
        let text = update.hints.first?.text
        if text != hint {
            hint = text
            events.append(("hint", ["text": text ?? ""]))
        }
        if update.isMovingTooFast != isSlower {
            isSlower = update.isMovingTooFast
            events.append(("slower", ["showing": isSlower]))
        }
        return events
    }
}
