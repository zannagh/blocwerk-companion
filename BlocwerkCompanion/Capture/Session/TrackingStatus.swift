import ARKit

/// The part of ARKit's tracking state the capture flow acts on.
enum TrackingStatus: Equatable, Sendable {
    case normal
    case relocalizing
    case limited
    case notAvailable

    init(_ state: ARCamera.TrackingState) {
        switch state {
        case .normal: self = .normal
        case .limited(.relocalizing): self = .relocalizing
        case .limited: self = .limited
        case .notAvailable: self = .notAvailable
        }
    }
}
