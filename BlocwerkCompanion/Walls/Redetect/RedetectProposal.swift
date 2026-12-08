import Foundation

/// One card of a re-detect plan; accepting it sends its key.
struct RedetectProposal: Decodable, Equatable, Identifiable, Sendable {
    let key: String
    /// BetterShape, HandShape, Split, Merge, Stack, NewHold, NotFound…
    let kind: String
    let otherHoldIds: [UUID]
    /// The detections it comes from, by index.
    let detections: [Int]
    /// The web accepts it in its "safe" bulk step.
    let safe: Bool
    /// Why the detected shape is likely worse than the stored one; `None` when it is not.
    let doubt: String
    let earlier: RedetectEarlier?

    var id: String {
        key
    }
}
