import Foundation
import Testing
import simd
@testable import Blocwerk

/// The manifest must match the server's `blocwerk-scan/1` (`docs/scan-package.md`) name for name.
struct CaptureManifestTests {
    private func object(_ value: some Encodable) throws -> [String: Any] {
        let data = try CaptureManifest.encoder().encode(value)
        return try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
    }

    private func keys(_ value: Any?) throws -> [String] {
        try #require(value as? [String: Any]).keys.sorted()
    }

    private func first(_ value: Any?) throws -> [String: Any] {
        try #require((value as? [[String: Any]])?.first)
    }

    @Test func usesTheServersTopLevelFieldNames() throws {
        let json = try object(Fixtures.filledManifest())

        #expect(json.keys.sorted() == [
            "app", "coverage", "depth", "device", "exposureLock", "files", "frames", "mesh", "referencePlane",
            "scanId", "schemaVersion", "segments", "startedAt", "synthetic", "video", "wallId",
        ])
        #expect(json["schemaVersion"] as? String == "blocwerk-scan/1")
        #expect(json["scanId"] as? String == "1A2B3C4D-0000-4000-8000-000000000001")
        #expect(json["startedAt"] as? String == "2027-01-15T08:00:00Z")
    }

    @Test func usesTheServersNestedFieldNames() throws {
        let json = try object(Fixtures.filledManifest())
        let segment = try first(json["segments"])
        let frame = try first(json["frames"])

        #expect(try keys(json["app"]) == ["build", "version"])
        #expect(try keys(json["device"]) == ["model", "osVersion"])
        #expect(try keys(json["video"]) == ["codec", "fps", "height", "width"])
        #expect(try keys(json["exposureLock"]) == [
            "exposureDurationSeconds", "iso", "lensPosition", "lockedAt",
            "whiteBalanceBlue", "whiteBalanceGreen", "whiteBalanceRed",
        ])
        #expect(segment.keys.sorted() == ["endTime", "exposureLock", "id", "startTime", "videos"])
        #expect(try keys(segment["exposureLock"]) == [
            "exposureDurationSeconds", "exposureLocked", "focusLocked", "iso", "lensPosition", "lockedAt",
            "whiteBalanceBlue", "whiteBalanceGreen", "whiteBalanceLocked", "whiteBalanceRed",
        ])
        #expect(try first(segment["videos"]).keys.sorted() == ["file", "startTime"])
        #expect(frame.keys.sorted() == ["camera", "intrinsics", "pose", "segment", "t", "tracking"])
        #expect(try keys(frame["intrinsics"]) == ["cx", "cy", "fx", "fy"])
        #expect(try keys(frame["camera"]) == ["exposureDurationSeconds", "iso", "lensPosition", "whiteBalanceGains"])
        #expect(try keys(json["referencePlane"]) == ["normal", "point"])
        #expect(try keys(json["coverage"]) == ["bins", "patchSizeMeters", "percentGreen"])
        #expect(try first(json["depth"]).keys.sorted() == [
            "confidenceFile", "file", "height", "segment", "t", "width",
        ])
        #expect(try keys(json["mesh"]) == ["file"])
        #expect(try first(json["files"]).keys.sorted() == ["bytes", "name", "sha256"])
    }

    @Test func writesValuesInTheServersShapes() throws {
        let json = try object(Fixtures.filledManifest())
        let frame = try first(json["frames"])
        let video = try #require(json["video"] as? [String: Any])
        let lock = try #require(json["exposureLock"] as? [String: Any])

        let plane = try #require(json["referencePlane"] as? [String: Any])
        #expect(plane["point"] as? [Double] == [0, 1.5, -2] && plane["normal"] as? [Double] == [0, 0, 1])
        #expect(json["wallBox"] == nil)
        #expect((frame["pose"] as? [Double])?.count == 16)
        #expect(frame["tracking"] as? String == "normal")
        #expect(video["codec"] as? String == "hevc" && video["fps"] as? Int == 30)
        #expect(lock["whiteBalanceRed"] as? Double == 2 && lock["lockedAt"] as? Double == 99.5)
        #expect(lock["focusLocked"] == nil)
        let coverage = try #require(json["coverage"] as? [String: Any])
        #expect(coverage["percentGreen"] as? Double == 90)
        #expect(coverage["bins"] as? [String: Int] == ["frontal": 950, "lookingUp": 40])
        #expect(json["synthetic"] as? Bool == false)
    }

    @Test func leavesOutWhatIsNotKnownYet() throws {
        let json = try object(Fixtures.manifest())

        #expect(json["wallId"] == nil && json["video"] == nil && json["mesh"] == nil)
        #expect(json["synthetic"] == nil && json["coverage"] == nil && json["referencePlane"] == nil)
        #expect(!Fixtures.manifest().isComplete)
    }

    @Test func roundTripsAFilledManifest() throws {
        let manifest = Fixtures.filledManifest()
        let data = try CaptureManifest.encoder().encode(manifest)

        #expect(try CaptureManifest.decoder().decode(CaptureManifest.self, from: data) == manifest)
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
