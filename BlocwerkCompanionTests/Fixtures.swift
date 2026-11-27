import CoreVideo
import Foundation
import simd
import Testing
@testable import Blocwerk

enum Fixtures {
    static let intrinsics = CameraIntrinsics(fx: 2800, fy: 2800, cx: 1920, cy: 1080, width: 3840, height: 2160)

    static let exposure = ExposureInfo(
        duration: 0.008, offset: 0, ambientIntensity: 900, colorTemperature: 5200)

    static let camera = CameraState(
        lensPosition: 0.7, iso: 200, exposureDuration: 0.008, whiteBalanceGains: [2, 1, 1.8])

    static func manifest() -> CaptureManifest {
        CaptureManifest(
            scanId: UUID(uuidString: "1A2B3C4D-0000-4000-8000-000000000001")!,
            startedAt: Date(timeIntervalSince1970: 1_800_000_000),
            device: CaptureDevice(model: "iPhone18,1", systemVersion: "26.0", appVersion: "0.1 (1)"))
    }

    static func filledManifest() -> CaptureManifest {
        var manifest = manifest()
        let lock = CameraLockInfo(
            exposureLocked: true, whiteBalanceLocked: true, focusLocked: false,
            exposureDuration: 0.008, iso: 200, lensPosition: 0.7, whiteBalanceGains: [2, 1, 1.8])
        manifest.segments = [0, 1].map { id in
            CaptureSegment(
                id: id, worldFrame: id, start: Double(id * 10), end: Double(id * 10 + 5), frameCount: 150,
                video: VideoInfo(
                    file: CaptureRecorder.videoName(segment: id), codec: "hevc", width: 3840, height: 2160,
                    timeOffset: Double(id * 10)),
                cameraLock: lock)
        }
        let box = WallBox(floorStart: [-2, 0, -2], floorEnd: [2, 0, -2], height: 3)
        manifest.wallBox = WallBoxRecord(box, worldFrame: 0)
        manifest.mesh = MeshInfo(file: CaptureRecorder.meshName, vertexCount: 3, faceCount: 1, worldFrame: 1)
        manifest.coverage = CoverageRecord(CoverageSummary(area: [.green: 9, .red: 1], patchCount: 1000))
        manifest.files = [PackageFile(name: "frames.jsonl", bytes: 3, sha256: "abc")]
        return manifest
    }

    static func frameRecord() -> FrameRecord {
        FrameRecord(
            index: 6, timestamp: 12.5, videoTime: 0.2, segment: 0,
            pose: matrix_identity_float4x4.columnMajorElements,
            intrinsics: intrinsics, exposure: exposure, camera: camera, trackingState: "normal",
            depth: DepthReference(
                file: "depth/f000006.png", confidence: "confidence/f000006.png",
                width: 256, height: 192))
    }

    static func frame(at timestamp: Double, withDepth: Bool) throws -> FrameSample {
        let image = pixelBuffer(
            width: 640, height: 480, format: kCVPixelFormatType_420YpCbCr8BiPlanarFullRange)
        let depthBuffer = pixelBuffer(width: 5, height: 3, format: kCVPixelFormatType_DepthFloat32)
        let depth = try #require(PlaneData(copying: depthBuffer, format: .float32Metres))
        let confidence = PlaneData(width: 5, height: 3, format: .uint8Confidence, bytes: Data(count: 15))
        return FrameSample(
            timestamp: timestamp, image: CameraImage(pixelBuffer: image),
            intrinsics: intrinsics, pose: matrix_identity_float4x4.columnMajorElements,
            exposure: exposure, camera: camera, trackingState: "normal",
            depth: withDepth ? DepthSample(depth: depth, confidence: confidence) : nil)
    }

    static func pixelBuffer(width: Int, height: Int, format: OSType) -> CVPixelBuffer {
        var buffer: CVPixelBuffer?
        let attributes = [kCVPixelBufferIOSurfacePropertiesKey: [String: String]()] as CFDictionary
        CVPixelBufferCreate(nil, width, height, format, attributes, &buffer)
        return buffer!
    }

    static func temporaryDirectory() -> URL {
        URL.temporaryDirectory.appending(path: "tests-\(UUID().uuidString)", directoryHint: .isDirectory)
    }
}
