import Foundation

/// How a batch save ended.
enum PanelHoldOutcome: Equatable, Sendable {
    case saved(PanelHoldSaved)
    case stopped(PanelHoldStopped)
}
