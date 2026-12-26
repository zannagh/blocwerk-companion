import Foundation

/// A past session that was not added. The same times and boulders send the same request again.
struct UnsavedPastSession: Equatable, Sendable {
    let request: PastSessionRequest
    /// Some try's answer was lost, so the instance may have the session, whatever later tries say, until it answers.
    var mayHaveArrived = false
}
