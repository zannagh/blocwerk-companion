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
            camera: cameraState(),
            trackingState: TrackingMessage.code(for: camera.trackingState),
            depth: includingDepth ? depth(of: frame) : nil)
    }

    private static func cameraState() -> CameraState? {
        guard let device = ARWorldTrackingConfiguration.configurableCaptureDeviceForPrimaryCamera else {
            return nil
        }
        let gains = device.deviceWhiteBalanceGains
        return CameraState(
            lensPosition: device.lensPosition, iso: device.iso,
            exposureDuration: device.exposureDuration.seconds,
            whiteBalanceGains: [gains.redGain, gains.greenGain, gains.blueGain])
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
