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
        await recorder.resume(SegmentPlan())
        try await record(recorder, from: 20, count: 5)
        await recorder.setReferencePlane(CoverageFixtures.reference)

        let stats = try await recorder.finish(mesh: mesh())

        let manifest = try manifest(in: recorder.directory)
        #expect(manifest.isComplete)
        #expect(stats.segmentCount == 2)
        #expect(manifest.segments.map(\.id) == [0, 1])
        #expect(manifest.segments[1].videos == [VideoPiece(file: "video/seg1-000.mov", startTime: 20)])
        #expect(manifest.segments[1].startTime == 20)
        #expect(Set(manifest.frames.map(\.segment)) == [0, 1])
        #expect(manifest.frames.allSatisfy { frame in
            let segment = manifest.segments[frame.segment]
            return frame.t >= segment.startTime && frame.t <= segment.endTime
        })
        #expect(manifest.depth.map(\.segment) == [0, 1])
        #expect(manifest.mesh?.file == "mesh/arkit.ply")
        #expect(manifest.referencePlane == CoverageFixtures.reference)
        let names = Set(manifest.files.map(\.name))
        #expect(names == Set(["video/seg0-000.mov", "video/seg1-000.mov", "mesh/arkit.ply"]
            + manifest.depth.map(\.file) + manifest.depth.map(\.confidenceFile)))
    }

    @Test func everyTimeCountsFromTheRecordingsStartAcrossAPause() async throws {
        let root = Fixtures.temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: root) }
        let recorder = CaptureRecorder(root: root, manifest: Fixtures.manifest(), origin: 5000)
        try await record(recorder, from: 5000.5, count: 5)
        try await recorder.pause()
        await recorder.resume(SegmentPlan())
        try await record(recorder, from: 5010, count: 5)
        try await recorder.finish(mesh: mesh())

        let manifest = try manifest(in: recorder.directory)
        #expect(manifest.isComplete)
        #expect(manifest.segments.map(\.startTime) == [0.5, 10])
        #expect(manifest.segments.flatMap(\.videos).map(\.startTime) == [0.5, 10])
        #expect(manifest.segments.map(\.exposureLock?.lockedAt) == [0.5, 10])
        #expect(manifest.exposureLock?.lockedAt == 0.5)
        #expect(manifest.depth.map(\.t) == [0.5, 10])
        #expect(manifest.frames.allSatisfy { frame in
            let segment = manifest.segments[frame.segment]
            return frame.t >= segment.startTime && frame.t <= segment.endTime && frame.t < 11
        })
    }

    @Test func cutsALongSegmentIntoVideoPieces() async throws {
        let root = Fixtures.temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: root) }
        let recorder = CaptureRecorder(root: root, manifest: Fixtures.manifest(), pieceDuration: 0.1)
        try await record(recorder, from: 10, count: 8)

        _ = try await recorder.finish()

        let manifest = try manifest(in: recorder.directory)
        let pieces = manifest.segments[0].videos
        #expect(manifest.isComplete)
        #expect(pieces.count >= 2)
        #expect(pieces.first?.file == "video/seg0-000.mov" && pieces.last?.file.hasPrefix("video/seg0-00") == true)
        #expect(pieces.map(\.startTime) == pieces.map(\.startTime).sorted())
        #expect(Set(manifest.files.map(\.name)).isSuperset(of: pieces.map(\.file)))
    }

    @Test func resumingAClosedPackageDoesNothing() async throws {
        let root = Fixtures.temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: root) }
        let recorder = CaptureRecorder(root: root, manifest: Fixtures.manifest())
        try await record(recorder, from: 1, count: 2)
        _ = try await recorder.finish()

        await recorder.resume(SegmentPlan())

        #expect(try await recorder.record(Fixtures.frame(at: 5, withDepth: false)) == false)
        #expect(await recorder.isPaused)
    }

    @Test func pausedTimeDoesNotCountTowardsTheLimit() async throws {
        let root = Fixtures.temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: root) }
        let recorder = CaptureRecorder(root: root, manifest: Fixtures.manifest())
        try await record(recorder, from: 10, count: 4)
        try await recorder.pause()
        await recorder.resume(SegmentPlan())
        // Resumed 100 s later: the pause must not count.
        try await record(recorder, from: 110, count: 4)

        let stats = try await recorder.finish()

        let manifest = try manifest(in: recorder.directory)
        let recorded = manifest.segments.reduce(0) { $0 + ($1.endTime - $1.startTime) }
        #expect(stats.segmentCount == 2)
        #expect(abs(stats.duration - recorded) < 1e-9)
        #expect(stats.duration < 1)
        #expect(CaptureLimits().stopReason(freeBytes: nil, elapsed: stats.duration) == nil)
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
