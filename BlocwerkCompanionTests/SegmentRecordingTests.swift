import AVFoundation
import Foundation
import Testing
@testable import Blocwerk

struct SegmentRecordingTests {
    private func record(_ recorder: CaptureRecorder, from start: Double, count: Int) async throws {
        for index in 0..<count {
            try await recorder.record(Fixtures.frame(at: start + Double(index) / 30, withDepth: index == 0))
            try await Task.sleep(for: .milliseconds(33))
        }
    }

    private func manifest(in directory: URL) throws -> CaptureManifest {
        let data = try Data(contentsOf: directory.appending(path: CaptureManifest.fileName))
        return try CaptureManifest.decoder().decode(CaptureManifest.self, from: data)
    }

    private func mesh() -> MeshSnapshot {
        var mesh = MeshSnapshot(worldFrame: 1)
        mesh.append(vertices: [[0, 0, 0], [1, 0, 0], [0, 1, 0]], indices: [0, 1, 2], classifications: [1])
        return mesh
    }

    @Test func pauseAndResumeMakeASecondSegmentInTheSamePackage() async throws {
        let root = Fixtures.temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: root) }
        let recorder = CaptureRecorder(root: root, manifest: Fixtures.manifest())
        try await record(recorder, from: 10, count: 5)
        try await recorder.pause()
        #expect(try await recorder.record(Fixtures.frame(at: 11, withDepth: false)) == false)
        await recorder.resume(SegmentPlan(worldFrame: 1))
        try await record(recorder, from: 20, count: 5)
        await recorder.setWallBox(WallBoxRecord(CoverageFixtures.box, worldFrame: 0))

        let stats = try await recorder.finish(mesh: mesh())

        let manifest = try manifest(in: recorder.directory)
        let lines = try String(contentsOf: recorder.directory.appending(path: "frames.jsonl"), encoding: .utf8)
            .split(separator: "\n")
            .map { try JSONDecoder().decode(FrameRecord.self, from: Data($0.utf8)) }
        #expect(manifest.complete)
        #expect(stats.segmentCount == 2)
        #expect(manifest.segments.map(\.worldFrame) == [0, 1])
        #expect(manifest.segments.map(\.frameCount).reduce(0, +) == manifest.frameCount)
        #expect(manifest.segments[1].video?.file == "video/seg1-000.mov")
        #expect(manifest.segments[1].video?.timeOffset == 20)
        #expect(lines.filter { $0.segment == 1 }.first?.videoTime == 0)
        #expect(Set(lines.map(\.segment)) == [0, 1])
        #expect(manifest.mesh?.faceCount == 1 && manifest.wallBox != nil)
        let names = Set(manifest.files.map(\.name))
        #expect(names.isSuperset(of: ["video/seg0-000.mov", "video/seg1-000.mov", "mesh/arkit.ply", "frames.jsonl"]))
    }

    @Test func resumingAClosedPackageDoesNothing() async throws {
        let root = Fixtures.temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: root) }
        let recorder = CaptureRecorder(root: root, manifest: Fixtures.manifest())
        try await record(recorder, from: 1, count: 2)
        _ = try await recorder.finish()

        await recorder.resume(SegmentPlan(worldFrame: 0))

        #expect(try await recorder.record(Fixtures.frame(at: 5, withDepth: false)) == false)
        #expect(await recorder.isPaused)
    }

    @Test func plyHasAHeaderAndTheBinaryBody() throws {
        let data = PLYWriter.data(for: mesh())
        let header = PLYWriter.header(for: mesh())

        #expect(String(decoding: data.prefix(header.utf8.count), as: UTF8.self) == header)
        #expect(header.contains("element vertex 3\n") && header.contains("element face 1\n"))
        #expect(data.count == header.utf8.count + 3 * 12 + (1 + 12 + 1))
        #expect(data.last == 1)
    }

    @Test func sampleSplitKeepsTheTriangleArea() {
        let triangle = SurfaceTriangle(a: [0, 0, 0], b: [1, 0, 0], c: [0, 1, 0])

        let samples = triangle.samples(spacing: 0.1)

        #expect(samples.count == 225)
        #expect(abs(samples.reduce(0) { $0 + $1.area } - 0.5) < 1e-4)
        #expect(samples.allSatisfy { $0.position.x + $0.position.y <= 1 && $0.normal == [0, 0, 1] })
    }
}
