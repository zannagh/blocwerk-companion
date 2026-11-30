import ARKit

enum CaptureConfiguration {
    /// Autofocus stays on, also while recording: at 0.3–1 m the depth of field is a few
    /// centimetres, so a lens locked for the far pass would blur the close ones.
    static func make() -> ARWorldTrackingConfiguration {
        let configuration = ARWorldTrackingConfiguration()
        configuration.isAutoFocusEnabled = true
        configuration.worldAlignment = .gravity
        if let format = ARWorldTrackingConfiguration.recommendedVideoFormatFor4KResolution {
            configuration.videoFormat = format
        }
        configuration.sceneReconstruction = .mesh
        // Raw depth only: the package records it for our own fusion, and the coverage helper was
        // calibrated on it. Smoothed depth would cost ARKit extra work for nothing.
        configuration.frameSemantics = [.sceneDepth]
        return configuration
    }
}
