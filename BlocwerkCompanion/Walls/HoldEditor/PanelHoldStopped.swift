import Foundation

/// A batch that stopped at a failed step: why, and what stays saved (a retry sends only the rest).
struct PanelHoldStopped: Decodable, Equatable, Sendable {
    let message: String
    let saved: PanelHoldProgress
}
