import Foundation

/// A ready re-detect plan: its cards, and the detections they come from.
struct RedetectPlan: Decodable, Equatable, Sendable {
    let proposals: [RedetectProposal]
    /// Detections without a traceable outline, left out of the cards.
    let untraced: Int
}
