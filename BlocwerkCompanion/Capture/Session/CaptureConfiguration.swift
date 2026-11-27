import ARKit

enum CaptureConfiguration {
    /// - Parameter autoFocus: off while recording, so ARKit does not override the focus lock.
    static func make(autoFocus: Bool = true) -> ARWorldTrackingConfiguration {
        let configuration = ARWorldTrackingConfiguration()
        configuration.isAutoFocusEnabled = autoFocus
        configuration.worldAlignment = .gravity
        if let format = ARWorldTrackingConfiguration.recommendedVideoFormatFor4KResolution {
            configuration.videoFormat = format
        }
        configuration.sceneReconstruction = .mesh
        configuration.frameSemantics = [.sceneDepth, .smoothedSceneDepth]
        return configuration
    }
}
