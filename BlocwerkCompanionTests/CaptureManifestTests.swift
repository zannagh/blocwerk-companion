import Foundation
import Testing
import simd
@testable import Blocwerk

struct CaptureManifestTests {
    private func object(_ value: some Encodable) throws -> [String: Any] {
        let data = try CaptureManifest.encoder().encode(value)
        return try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
    }

    @Test func marksItselfAsSchemaOne() throws {
        let json = try object(Fixtures.manifest())

        #expect(json["schemaVersion"] as? Int == 1)
        #expect(json["schema"] as? String == "blocwerk-scan/1")
        #expect(json["synthetic"] as? Bool == false)
        #expect(json["startedAt"] as? String == "2027-01-15T08:00:00Z")
        #expect(json["scanId"] as? String == "1A2B3C4D-0000-4000-8000-000000000001")
        #expect(json["conventions"] is [String: Any])
    }

    @Test func usesTheExpectedTopLevelKeys() throws {
        let expected = [
            "appVersion", "complete", "conventions", "depthFrameCount", "deviceModel",
            "droppedFrameCount", "files", "frameCount", "framesFile", "iosVersion",
            "scanId", "schema", "schemaVersion", "segments", "startedAt", "synthetic",
        ]

        #expect(try object(Fixtures.manifest()).keys.sorted() == expected)
    }

    @Test func roundTripsAFilledManifest() throws {
        let manifest = Fixtures.filledManifest()
        let data = try CaptureManifest.encoder().encode(manifest)

        #expect(try CaptureManifest.decoder().decode(CaptureManifest.self, from: data) == manifest)
        #expect(manifest.segments[0].cameraLock?.isFullyLocked == false)
    }

    @Test func writesSegmentsWallBoxMeshAndCoverageWithTheirNames() throws {
        let json = try object(Fixtures.filledManifest())
        let segment = try #require((json["segments"] as? [[String: Any]])?.last)
        let video = try #require(segment["video"] as? [String: Any])
        let box = try #require(json["wallBox"] as? [String: Any])
        let mesh = try #require(json["mesh"] as? [String: Any])
        let coverage = try #require(json["coverage"] as? [String: Any])

        #expect(segment.keys.sorted() == ["cameraLock", "end", "frameCount", "id", "start", "video", "worldFrame"])
        #expect(segment["worldFrame"] as? Int == 1)
        #expect(video.keys.sorted() == ["codec", "file", "height", "timeOffset", "width"])
        #expect(box.keys.sorted() == [
            "back", "floorEnd", "floorStart", "front", "height", "normal", "top", "width", "worldFrame",
        ])
        #expect(box["top"] as? [Double] == [-2, 3, -2])
        #expect(mesh.keys.sorted() == ["faceCount", "file", "format", "vertexCount", "worldFrame"])
        #expect(coverage.keys.sorted() == ["area", "greenFraction", "patchCount", "patchSize"])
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
