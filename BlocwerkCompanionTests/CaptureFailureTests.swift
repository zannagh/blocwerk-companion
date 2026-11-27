import AVFoundation
import Foundation
import Testing
@testable import Blocwerk

struct CaptureFailureTests {
    private func manifest(in directory: URL) throws -> CaptureManifest {
        let data = try Data(contentsOf: directory.appending(path: "manifest.json"))
        return try CaptureManifest.decoder().decode(CaptureManifest.self, from: data)
    }

    private func logLines(in directory: URL) throws -> Int {
        let url = directory.appending(path: "frames.jsonl")
        return try String(contentsOf: url, encoding: .utf8).split(separator: "\n").count
    }

    private func videoFrames(in directory: URL) async throws -> Int {
        let asset = AVURLAsset(url: directory.appending(path: CaptureRecorder.videoName))
        let track = try #require(try await asset.loadTracks(withMediaType: .video).first)
        let reader = try AVAssetReader(asset: asset)
        let output = AVAssetReaderTrackOutput(track: track, outputSettings: nil)
        reader.add(output)
        reader.startReading()
        var count = 0
        while let buffer = output.copyNextSampleBuffer() {
            count += CMSampleBufferGetNumSamples(buffer)
        }
        return count
    }

    /// A repeated presentation time is something the asset writer cannot take: it fails.
    @Test func aFailedWriterLeavesAnIncompletePackageWithTheError() async throws {
        let root = Fixtures.temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: root) }
        let recorder = CaptureRecorder(root: root, manifest: Fixtures.manifest())
        try await recorder.record(Fixtures.frame(at: 1, withDepth: true))
        var failed = false
        for _ in 0..<20 where !failed {
            try await Task.sleep(for: .milliseconds(33))
            do {
                try await recorder.record(Fixtures.frame(at: 1, withDepth: false))
            } catch {
                failed = true
            }
        }
        try #require(failed)

        await #expect(throws: RecordingError.self) {
            try await recorder.finish()
        }

        let manifest = try manifest(in: recorder.directory)
        #expect(!manifest.complete)
        #expect(manifest.error != nil)
        #expect(manifest.frameCount >= 1)
        #expect(try logLines(in: recorder.directory) == manifest.frameCount)
    }

    @Test func finishingAWriterThatIsNotWritingThrowsInsteadOfCrashing() async throws {
        let root = Fixtures.temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: root) }
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        let writer = try VideoWriter(url: root.appending(path: "a.mov"), width: 640, height: 480)
        try await writer.finish()

        await #expect(throws: RecordingError.self) {
            try await writer.finish()
        }
    }

    @Test func aFailedDepthWriteLeavesNoVideoFrameWithoutALogLine() async throws {
        let root = Fixtures.temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: root) }
        let recorder = CaptureRecorder(root: root, manifest: Fixtures.manifest())
        try await recorder.record(Fixtures.frame(at: 1, withDepth: false))
        // A file where the directory was makes every depth write fail.
        let depth = recorder.directory.appending(path: "depth")
        try FileManager.default.removeItem(at: depth)
        try Data().write(to: depth)
        try await Task.sleep(for: .milliseconds(100))

        await #expect(throws: (any Error).self) {
            try await recorder.record(Fixtures.frame(at: 1.1, withDepth: true))
        }
        _ = try await recorder.finish()

        let manifest = try manifest(in: recorder.directory)
        #expect(try await videoFrames(in: recorder.directory) == 1)
        #expect(try logLines(in: recorder.directory) == 1)
        #expect(manifest.frameCount == 1 && manifest.depthFrameCount == 0)
        #expect(!manifest.complete && manifest.error != nil)
    }

    @Test func aCancelledCloseKeepsTheFramesAndSaysItIsIncomplete() async throws {
        let root = Fixtures.temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: root) }
        let recorder = CaptureRecorder(root: root, manifest: Fixtures.manifest())
        try await recorder.record(Fixtures.frame(at: 1, withDepth: true))
        let closing = Task {
            withUnsafeCurrentTask { $0?.cancel() }
            return try await recorder.finish()
        }

        await #expect(throws: RecordingError.self) {
            try await closing.value
        }

        let manifest = try manifest(in: recorder.directory)
        #expect(!manifest.complete && manifest.error != nil)
        #expect(manifest.frameCount == 1)
        #expect(try await videoFrames(in: recorder.directory) == 1)
    }

    @Test func theFrameLogCanTakeALineBack() throws {
        let url = Fixtures.temporaryDirectory().appendingPathExtension("jsonl")
        defer { try? FileManager.default.removeItem(at: url) }
        let log = try FrameLog(url: url)
        try log.append(Fixtures.frameRecord())
        let mark = log.byteCount
        try log.append(Fixtures.frameRecord())

        try log.truncate(to: mark)
        try log.append(Fixtures.frameRecord())
        try log.close()

        #expect(try Data(contentsOf: url).count == 2 * mark)
    }
}
