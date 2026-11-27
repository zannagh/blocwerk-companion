import CoreVideo
import Foundation
import simd
import Testing
@testable import Blocwerk

enum Fixtures {
    static let intrinsics = CameraIntrinsics(fx: 2800, fy: 2800, cx: 1920, cy: 1080, width: 3840, height: 2160)

    static let camera = CameraState(
        lensPosition: 0.7, iso: 200, exposureDurationSeconds: 0.008, whiteBalanceGains: [2, 1, 1.8])

    static func manifest() -> CaptureManifest {
        CaptureManifest(
            scanId: UUID(uuidString: "1A2B3C4D-0000-4000-8000-000000000001")!,
            startedAt: Date(timeIntervalSince1970: 1_800_000_000),
            device: CaptureDevice(model: "iPhone18,1", osVersion: "26.0", appVersion: "0.1", appBuild: "7"))
    }

    /// A small package manifest with every field the server knows filled in.
    static func filledManifest() -> CaptureManifest {
        var manifest = manifest()
        manifest.wallId = UUID(uuidString: "00000000-0000-4000-8000-0000000000AA")
        manifest.video = VideoFormat(width: 3840, height: 2160, fps: 30)
        let lock = CameraLockInfo(
            exposureLocked: true, whiteBalanceLocked: true, focusLocked: false,
            exposureDuration: 0.008, iso: 200, lensPosition: 0.7, whiteBalanceGains: [2, 1, 1.8])
        manifest.exposureLock = ExposureLock(lock, at: 99.5)
        let box = WallBox(floorStart: [-2, 0, -2], floorEnd: [2, 0, -2], height: 3)
        manifest.wallBox = box.manifestPoints
        manifest.wallBoxReach = WallBoxReach(box)
        manifest.synthetic = false
        var summary = CoverageSummary(area: [.green: 9, .red: 1], patchCount: 1000)
        summary.binPatchCounts = ["frontal": 950, "lookingUp": 40]
        manifest.coverage = CoverageReport(summary)
        manifest.segments = [0, 1].map { id in
            CaptureSegment(
                id: id, startTime: Double(100 + id * 10), endTime: Double(105 + id * 10),
                videos: [VideoPiece(file: CaptureRecorder.videoName(segment: id, piece: 0), startTime: Double(100 + id * 10))],
                exposureLock: ExposureLock(lock, at: Double(100 + id * 10), withFlags: true))
        }
        manifest.frames = [FrameEntry(
            t: 100, segment: 0, pose: matrix_identity_float4x4.columnMajorElements,
            intrinsics: FrameIntrinsics(intrinsics), tracking: "normal", camera: camera)]
        manifest.depth = [DepthEntry(
            t: 100, segment: 0, file: "depth/f000000.png", confidenceFile: "confidence/f000000.png",
            width: 256, height: 192)]
        manifest.mesh = MeshFile(file: CaptureRecorder.meshName)
        manifest.files = [PackageFile(name: "depth/f000000.png", bytes: 3, sha256: "abc")]
        return manifest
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
            tracking: "normal", camera: camera,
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
