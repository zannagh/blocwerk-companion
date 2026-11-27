import ARKit

enum DeviceSupport {
    /// True on iPhones with a LiDAR scanner and 4K AR video. Always false in the simulator.
    static var isSupported: Bool {
        ARWorldTrackingConfiguration.isSupported
            && ARWorldTrackingConfiguration.supportsFrameSemantics([.sceneDepth, .smoothedSceneDepth])
            && ARWorldTrackingConfiguration.supportsSceneReconstruction(.mesh)
            && ARWorldTrackingConfiguration.recommendedVideoFormatFor4KResolution != nil
    }
}
