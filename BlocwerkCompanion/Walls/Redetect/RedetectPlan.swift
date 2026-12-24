import CoreGraphics
import Foundation

/// A ready re-detect plan: its cards, and the detections they come from.
struct RedetectPlan: Decodable, Equatable, Sendable {
    let proposals: [RedetectProposal]
    /// Detections without a traceable outline, left out of the cards.
    let untraced: Int
    /// What the detector saw, for the cards' pictures.
    let detections: [RedetectDetection]?
    /// The panel photo's width over its height.
    let photoAspect: Double?

    /// Whether a photo has the shape the plan was made on; another shape is an earlier photo of the panel.
    func fits(_ photo: CGSize) -> Bool {
        guard let photoAspect, photoAspect > 0, photo.height > 0 else {
            return false
        }
        return abs(photo.width / photo.height / photoAspect - 1) < 0.01
    }
}
