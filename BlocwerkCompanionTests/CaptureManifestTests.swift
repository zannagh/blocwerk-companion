import Foundation
import Testing
import simd
@testable import Blocwerk

struct CaptureManifestTests {
    private func object(_ value: some Encodable) throws -> [String: Any] {
        let data = try CaptureManifest.encoder().encode(value)
        return try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
    }

    @Test func marksItselfAsPrototypeSchemaZero() throws {
        let json = try object(Fixtures.manifest())

        #expect(json["schemaVersion"] as? Int == 0)
        #expect(json["schema"] as? String == "blocwerk-scan/0-prototype")
        #expect(json["prototype"] as? Bool == true)
        #expect(json["startedAt"] as? String == "2027-01-15T08:00:00Z")
        #expect(json["scanId"] as? String == "1A2B3C4D-0000-4000-8000-000000000001")
        #expect(json["conventions"] is [String: Any])
    }

    @Test func usesTheExpectedTopLevelKeys() throws {
        let expected = [
            "appVersion", "complete", "conventions", "depthFrameCount", "deviceModel",
            "droppedFrameCount", "files", "frameCount", "framesFile", "iosVersion", "prototype",
            "scanId", "schema", "schemaVersion", "segments", "startedAt",
        ]

        #expect(try object(Fixtures.manifest()).keys.sorted() == expected)
    }

    @Test func roundTripsAFilledManifest() throws {
        var manifest = Fixtures.manifest()
        manifest.video = VideoInfo(file: "video/seg0-000.mov", codec: "hevc", width: 3840, height: 2160)
        manifest.cameraLock = CameraLockInfo(
            exposureLocked: true, whiteBalanceLocked: true, focusLocked: false,
            exposureDuration: 0.008, iso: 200, lensPosition: 0.7, whiteBalanceGains: [2, 1, 1.8])
        manifest.segments = [CaptureSegment(id: 0, start: 1, end: 2)]
        manifest.files = [PackageFile(name: "frames.jsonl", bytes: 3, sha256: "abc")]
        let data = try CaptureManifest.encoder().encode(manifest)

        #expect(try CaptureManifest.decoder().decode(CaptureManifest.self, from: data) == manifest)
        #expect(manifest.cameraLock?.isFullyLocked == false)
    }

    @Test func usesTheExpectedFrameKeys() throws {
        let json = try object(Fixtures.frameRecord())
        let expected = [
            "camera", "depth", "exposure", "index", "intrinsics", "pose", "segment", "timestamp",
            "trackingState", "videoTime",
        ]
        let intrinsics = try #require(json["intrinsics"] as? [String: Any])

        #expect(json.keys.sorted() == expected)
        #expect(intrinsics.keys.sorted() == ["cx", "cy", "fx", "fy", "height", "width"])
    }

    @Test func readsPoseAndIntrinsicsInTheDocumentedOrder() {
        var transform = matrix_identity_float4x4
        transform.columns.3 = SIMD4<Float>(1, 2, 3, 1)
        let matrix = simd_float3x3(columns: ([10, 0, 0], [0, 20, 0], [30, 40, 1]))

        #expect(Array(transform.columnMajorElements[12...]) == [1, 2, 3, 1])
        #expect(CameraIntrinsics(matrix: matrix, width: 4, height: 3)
            == CameraIntrinsics(fx: 10, fy: 20, cx: 30, cy: 40, width: 4, height: 3))
    }
}
