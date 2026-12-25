import AVFoundation
import Foundation
import Testing
@testable import Blocwerk

struct CaptureFailureTests {
    private func manifest(in directory: URL) throws -> CaptureManifest {
        let data = try Data(contentsOf: directory.appending(path: "manifest.json"))
        return try CaptureManifest.decoder().decode(CaptureManifest.self, from: data)
    }

    private func frameCount(in directory: URL) throws -> Int {
        try manifest(in: directory).frames.count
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

    /// Asks every few milliseconds until it is so. The writer works on its own time, which a busy machine stretches: the
    /// limit is only there to end a test whose writer never gets there.
    private func waits(until isSo: () async throws -> Bool) async throws -> Bool {
        let limit = ContinuousClock.now + .seconds(60)
        while ContinuousClock.now < limit {
            if try await isSo() {
                return true
            }
            try await Task.sleep(for: .milliseconds(10))
        }
        return false
    }

    /// A repeated presentation time is something the asset writer cannot take: it fails.
    @Test func aFailedWriterLeavesAnIncompletePackageWithTheError() async throws {
        let root = Fixtures.temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: root) }
        let recorder = CaptureRecorder(root: root, manifest: Fixtures.manifest())
        try await recorder.record(Fixtures.frame(at: 1, withDepth: true))
        let repeated = try Fixtures.frame(at: 1, withDepth: false)
        try #require(await waits {
            do {
                try await recorder.record(repeated)
                return false
            } catch {
                return true
            }
        })

        await #expect(throws: RecordingError.self) {
            try await recorder.finish()
        }

        let manifest = try manifest(in: recorder.directory)
        #expect(!manifest.isComplete)
        #expect(manifest.frames.count >= 1)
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
        // While the encoder is busy a frame is dropped before its depth is written.
        try #require(await waits { await recorder.isReadyForFrame })

        await #expect(throws: (any Error).self) {
            try await recorder.record(Fixtures.frame(at: 1.1, withDepth: true))
        }
        _ = try await recorder.finish()

        let manifest = try manifest(in: recorder.directory)
        #expect(try await videoFrames(in: recorder.directory) == 1)
        #expect(try frameCount(in: recorder.directory) == 1)
        #expect(manifest.frames.count == 1 && manifest.depth.isEmpty)
        #expect(!manifest.isComplete)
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
        #expect(!manifest.isComplete)
        #expect(manifest.frames.count == 1)
        #expect(try await videoFrames(in: recorder.directory) == 1)
    }
}
