import CoreVideo
import Foundation
import simd

/// Renders the synthetic wall from the virtual camera: the video frame, the depth map from the
/// geometry and the exact pose and intrinsics.
struct MockFrameRenderer: Sendable {
    /// 720p, the smallest video the server takes: the same field of view as ARKit's 4K
    /// (about 66° across) at a third of the size, so the software renderer keeps up.
    static let intrinsics = CameraIntrinsics(fx: 986.7, fy: 986.7, cx: 640, cy: 360, width: 1280, height: 720)
    static let depthSize = (width: 256, height: 192)
    /// Short, like a bright gym: the path moves at a brisk pace.
    static let exposureDuration = 1.0 / 500
    static let ambientIntensity = 1000.0
    /// What the virtual camera "locks" at the start of a segment: plausible values for a
    /// bright gym, all locked.
    static let cameraLock = CameraLockInfo(
        exposureLocked: true, whiteBalanceLocked: true, focusLocked: true,
        exposureDuration: exposureDuration, iso: 200, lensPosition: 0.6, whiteBalanceGains: [1.9, 1, 1.7])
    /// Start of the virtual clock, like an ARFrame timestamp.
    static let clockStart: TimeInterval = 1000

    let rasterizer: SoftwareRasterizer

    init(scene: any MockScene) {
        rasterizer = SoftwareRasterizer(triangles: scene.triangles, textures: scene.textures)
    }

    @concurrent
    func render(pose: simd_float4x4, time: TimeInterval, withDepth: Bool) async -> MockFrame? {
        let camera = CoverageCamera(transform: pose, intrinsics: Self.intrinsics)
        let image = rasterizer.render(
            camera: camera, width: Self.intrinsics.width, height: Self.intrinsics.height, shaded: true)
        let depth = rasterizer.render(
            camera: camera, width: Self.depthSize.width, height: Self.depthSize.height, shaded: false)
        guard let buffer = MockPixelBuffer.make(from: image) else {
            return nil
        }
        let timestamp = Self.clockStart + time
        let sample = FrameSample(
            timestamp: timestamp, image: CameraImage(pixelBuffer: buffer), intrinsics: Self.intrinsics,
            pose: pose.columnMajorElements, tracking: "normal", camera: nil,
            depth: withDepth ? Self.depthSample(depth) : nil)
        let visibility = DepthMapVisibility(
            depth: depth.depth, confidence: nil, width: depth.width, height: depth.height,
            imageWidth: Self.intrinsics.width, imageHeight: Self.intrinsics.height)
        let coverage = CoverageFrame(
            camera: camera, timestamp: timestamp, depth: visibility,
            exposureDuration: Self.exposureDuration, ambientIntensity: Self.ambientIntensity)
        return MockFrame(sample: sample, coverage: coverage)
    }

    /// Exact depth, all of it high confidence.
    private static func depthSample(_ image: RasterImage) -> DepthSample {
        let bytes = image.depth.withUnsafeBufferPointer { Data(buffer: $0) }
        let count = image.width * image.height
        return DepthSample(
            depth: PlaneData(width: image.width, height: image.height, format: .float32Metres, bytes: bytes),
            confidence: PlaneData(
                width: image.width, height: image.height, format: .uint8Confidence,
                bytes: Data(repeating: 2, count: count)))
    }
}
