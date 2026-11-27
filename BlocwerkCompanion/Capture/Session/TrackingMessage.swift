import ARKit

enum TrackingMessage {
    /// The value stored with each frame: `normal`, `limited` or `notAvailable`.
    static func code(for state: ARCamera.TrackingState) -> String {
        switch state {
        case .normal: "normal"
        case .notAvailable: "notAvailable"
        case .limited: "limited"
        }
    }

    /// A hint for the user, or nil while tracking is good.
    static func text(for state: ARCamera.TrackingState) -> String? {
        switch state {
        case .normal: nil
        case .notAvailable: "Tracking is not available."
        case .limited(.initializing): "Starting tracking…"
        case .limited(.excessiveMotion): "Move more slowly."
        case .limited(.insufficientFeatures): "Point at a surface with more detail or more light."
        case .limited(.relocalizing): "Finding the previous position…"
        case .limited: "Tracking is limited."
        }
    }
}
