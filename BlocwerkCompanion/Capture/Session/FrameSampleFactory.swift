import ARKit

enum FrameSampleFactory {
    /// Copies what is recorded out of the frame.
    static func make(from frame: ARFrame, includingDepth: Bool) -> FrameSample {
        let camera = frame.camera
        let image = CameraImage(pixelBuffer: frame.capturedImage)
        return FrameSample(
            timestamp: frame.timestamp,
            image: image,
            intrinsics: CameraIntrinsics(
                matrix: camera.intrinsics, width: image.width, height: image.height),
            pose: camera.transform.columnMajorElements,
            exposure: ExposureInfo(
                duration: camera.exposureDuration,
                offset: camera.exposureOffset,
                ambientIntensity: frame.lightEstimate.map { Double($0.ambientIntensity) },
                colorTemperature: frame.lightEstimate.map { Double($0.ambientColorTemperature) }),
            trackingState: TrackingMessage.code(for: camera.trackingState),
            depth: includingDepth ? depth(of: frame) : nil)
    }

    /// Raw scene depth. Smoothed depth is not recorded.
    private static func depth(of frame: ARFrame) -> DepthSample? {
        guard let sceneDepth = frame.sceneDepth,
              let depth = PlaneData(copying: sceneDepth.depthMap, format: .float32Metres)
        else {
            return nil
        }
        let confidence = sceneDepth.confidenceMap.flatMap {
            PlaneData(copying: $0, format: .uint8Confidence)
        }
        return DepthSample(depth: depth, confidence: confidence)
    }
}
