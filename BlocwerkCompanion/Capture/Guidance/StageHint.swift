import Foundation

/// The hint of a stage that is not about one part of the wall.
enum StageHint: Equatable, Hashable, Sendable {
    /// Far passes: too close; metres now.
    case stepBackFar(now: Float)
    /// Far passes at the right distance.
    case walkAlong
    /// The closing pass: far enough, now on to where the scan started.
    case walkToStart(HintDirection)
    /// All four stages are done.
    case allDone
    /// The last stage stopped gaining, so the scan moved on: what comes next.
    case movedOn(ScanStage, fromTheSide: Bool)

    var text: String {
        switch self {
        case .stepBackFar(let now):
            "Step back to 2.5–3 m (now " + String(format: "%.1f", now) + " m)"
        case .walkAlong: "Walk slowly along the wall, about one step every two seconds"
        case .walkToStart(let direction):
            direction == .ahead ? "Walk on to where you started" : "Walk back to where you started, \(direction.phrase)"
        case .allDone: "All four stages done: finish when you like"
        case .movedOn(_, fromTheSide: true): "Nothing new from the front: next, the same strips from about 30° to the side"
        case .movedOn(let stage, _): "Nothing new here for a minute: next, \(stage.number) · \(stage.title)"
        }
    }

    var systemImage: String {
        switch self {
        case .stepBackFar: "arrow.down.backward"
        case .walkAlong: "figure.walk"
        case .walkToStart(let direction): direction == .ahead ? "figure.walk" : direction.systemImage
        case .allDone: "checkmark.circle"
        case .movedOn: "forward.end"
        }
    }
}
