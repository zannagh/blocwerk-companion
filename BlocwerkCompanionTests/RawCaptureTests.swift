import Foundation
import simd
import Testing
@testable import Blocwerk

struct RawCaptureTests {
    private func folder() -> URL {
        let url = URL.temporaryDirectory.appending(path: "raw-\(UUID().uuidString)", directoryHint: .isDirectory)
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    private func lines(_ url: URL) throws -> [String] {
        try String(contentsOf: url, encoding: .utf8).split(separator: "\n").map(String.init)
    }

    @Test func eventsAreJSONLinesOnTheSessionClock() throws {
        let directory = folder()
        let raw = RawCapture(directory: directory, origin: 0)
        raw.event("paused", at: 12.5, ["message": "hot"])
        raw.event("tracking", at: 13, ["state": "limited", "reason": "excessiveMotion"])
        raw.close()
        let written = try lines(directory.appending(path: RawCapture.eventsFile))
        #expect(written.count == 2)
        let first = try JSONSerialization.jsonObject(with: Data(written[0].utf8)) as? [String: Any]
        #expect(first?["event"] as? String == "paused")
        #expect(first?["t"] as? Double == 12.5)
        #expect(written[1].contains("excessiveMotion"))
        #expect(raw.describeFiles().map(\.name).contains(RawCapture.eventsFile))
        raw.event("late")
        #expect(try lines(directory.appending(path: RawCapture.eventsFile)).count == 2)
    }

    @Test func theStreamsCountFromTheRecordingsStart() throws {
        let directory = folder()
        let raw = RawCapture(directory: directory, origin: 5000)
        raw.event("paused", at: 5012.5)
        raw.event("now")
        raw.anchor("add", LoggedAnchor(
            id: UUID(), time: 5003, transform: matrix_identity_float4x4, vertexCount: 10, faceCount: 5))
        raw.close()
        #expect(raw.motion.origin == 5000)
        let times = try [RawCapture.eventsFile, RawCapture.anchorsFile].flatMap { name in
            try lines(directory.appending(path: name)).map { line in
                (try JSONSerialization.jsonObject(with: Data(line.utf8)) as? [String: Any])?["t"] as? Double
            }
        }
        #expect(times.count == 3)
        #expect(times.first == 12.5 && times.last == 3)
        // Without a time an event is now, on the same clock.
        #expect(abs((times[1] ?? 0) - (ProcessInfo.processInfo.systemUptime - 5000)) < 60)
    }

    @Test func anchorUpdatesAreKeptWhenTheAnchorMoves() throws {
        let directory = folder()
        let raw = RawCapture(directory: directory, origin: 0)
        let id = UUID()
        var anchor = LoggedAnchor(id: id, time: 1, transform: matrix_identity_float4x4, vertexCount: 10, faceCount: 5)
        raw.anchor("add", anchor)
        anchor.time = 1.1
        raw.anchor("update", anchor)
        anchor.vertexCount = 12
        raw.anchor("update", anchor)
        anchor.transform.columns.3.x = 0.01
        raw.anchor("update", anchor)
        anchor.time = 2.2
        anchor.vertexCount = 20
        raw.anchor("update", anchor)
        raw.anchor("remove", anchor)
        raw.close()
        let written = try lines(directory.appending(path: RawCapture.anchorsFile))
        // add, the move, the geometry change a second later, remove.
        #expect(written.count == 4)
        #expect(written[1].contains("\"op\":\"update\""))
        #expect(written[3].contains("\"op\":\"remove\""))
    }

    @Test func theManifestDocumentsTheRawStreams() throws {
        var manifest = CaptureManifest(
            scanId: UUID(), startedAt: Date(),
            device: CaptureDevice(model: "iPhone18,1", osVersion: "26.1", appVersion: "1", appBuild: "6"))
        manifest.capture = CaptureSettings()
        let data = try CaptureManifest.encoder().encode(manifest)
        let decoded = try CaptureManifest.decoder().decode(CaptureManifest.self, from: data)
        #expect(decoded.capture?.rawStreams.map(\.file) == RawCapture.fileNames)
        #expect(decoded.capture?.imuIntervalSeconds == 0.01)
        #expect(decoded.capture?.maximumDurationSeconds == 1800)
        #expect(decoded.capture?.videoBitRate == 30_000_000)
        #expect(decoded.capture?.depthIntervalSeconds == 0.1)
    }

    @Test func heatPausesOnlyWhenCritical() {
        #expect(ThermalPolicy(.serious) == .hot)
        #expect(ThermalPolicy(.serious).warning != nil)
        #expect(ThermalPolicy(.critical) == .stop)
        #expect(ThermalPolicy(.fair) == .normal)
    }
}
