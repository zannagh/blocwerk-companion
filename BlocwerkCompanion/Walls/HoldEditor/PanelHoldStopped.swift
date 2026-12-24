import Foundation

/// A batch that stopped at a failed step: why, and what stays saved (a retry sends only the rest).
struct PanelHoldStopped: Decodable, Equatable, Sendable {
    let message: String
    let saved: PanelHoldProgress
    /// On a 409 for stale holds: their state now, with the revision to edit on.
    var current: [PanelHold]?

    /// Why holds were refused, each reason once, in the message's order.
    var refusals: [String] {
        Set((saved.refused ?? [:]).values).sorted { place(of: $0) < place(of: $1) }
    }

    private func place(of reason: String) -> (Int, String) {
        let start = message.range(of: reason)?.lowerBound ?? message.endIndex
        return (message.distance(from: message.startIndex, to: start), reason)
    }
}
