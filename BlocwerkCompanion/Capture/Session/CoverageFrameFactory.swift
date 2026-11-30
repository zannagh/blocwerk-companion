import ARKit

enum CoverageFrameFactory {
    /// The live view uses the raw depth, the same the package keeps and the replay calibrates on.
    static func make(from frame: ARFrame) -> CoverageFrame {
        let camera = frame.camera
        let image = frame.capturedImage
        let intrinsics = CameraIntrinsics(
            matrix: camera.intrinsics,
            width: CVPixelBufferGetWidth(image), height: CVPixelBufferGetHeight(image))
        return CoverageFrame(
            camera: CoverageCamera(transform: camera.transform, intrinsics: intrinsics),
            timestamp: frame.timestamp,
            depth: visibility(of: frame.sceneDepth, intrinsics: intrinsics),
            exposureDuration: camera.exposureDuration,
            ambientIntensity: frame.lightEstimate.map { Double($0.ambientIntensity) })
    }

    private static func visibility(of depth: ARDepthData?, intrinsics: CameraIntrinsics) -> DepthMapVisibility? {
        guard let depth, let plane = PlaneData(copying: depth.depthMap, format: .float32Metres) else {
            return nil
        }
        let values = plane.bytes.withUnsafeBytes { Array($0.bindMemory(to: Float.self)) }
        let confidence = depth.confidenceMap
            .flatMap { PlaneData(copying: $0, format: .uint8Confidence) }
            .map { [UInt8]($0.bytes) }
        return DepthMapVisibility(
            depth: values, confidence: confidence, width: plane.width, height: plane.height,
            imageWidth: intrinsics.width, imageHeight: intrinsics.height)
    }
}
