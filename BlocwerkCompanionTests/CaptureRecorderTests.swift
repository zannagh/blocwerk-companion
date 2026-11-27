import AVFoundation
import CryptoKit
import Foundation
import Testing
@testable import Blocwerk

struct CaptureRecorderTests {
    /// Ten frames at 30 fps, depth on every fifth.
    private func record(in root: URL) async throws -> (CaptureRecorder, RecordingStats) {
        let recorder = CaptureRecorder(root: root, manifest: Fixtures.manifest())
        for index in 0..<10 {
            let frame = try Fixtures.frame(at: 50 + Double(index) / 30, withDepth: index % 5 == 0)
            try await recorder.record(frame)
            // The encoder takes real-time input; give it the time a camera would.
            try await Task.sleep(for: .milliseconds(33))
        }
        return (recorder, try await recorder.finish())
    }

    private func manifest(in directory: URL) throws -> CaptureManifest {
        let data = try Data(contentsOf: directory.appending(path: "manifest.json"))
        return try CaptureManifest.decoder().decode(CaptureManifest.self, from: data)
    }

    @Test func writesOneLogLinePerVideoFrame() async throws {
        let root = Fixtures.temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: root) }
        let (recorder, stats) = try await record(in: root)

        let log = try String(contentsOf: recorder.directory.appending(path: "frames.jsonl"), encoding: .utf8)
        let lines = try log.split(separator: "\n").map {
            try JSONDecoder().decode(FrameRecord.self, from: Data($0.utf8))
        }
        let video = AVURLAsset(url: recorder.directory.appending(path: "video/seg0-000.mov"))
        let track = try #require(try await video.loadTracks(withMediaType: .video).first)

        #expect(stats.frameCount + stats.droppedFrameCount == 10)
        #expect(lines.map(\.index) == Array(0..<stats.frameCount))
        #expect(lines.first?.videoTime == 0)
        #expect(try sampleCount(of: track, in: video) == stats.frameCount)
        #expect(try await track.load(.naturalSize) == CGSize(width: 640, height: 480))
    }

    @Test func closesWithAManifestThatMatchesTheFiles() async throws {
        let root = Fixtures.temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: root) }
        let (recorder, stats) = try await record(in: root)

        let manifest = try manifest(in: recorder.directory)
        let package = try #require(try PackageStore(root: root).packages().first)

        #expect(manifest.complete)
        #expect(manifest.frameCount == stats.frameCount)
        #expect(manifest.depthFrameCount == stats.depthFrameCount)
        #expect(manifest.files.count == 2 + 2 * stats.depthFrameCount)
        #expect(package.isComplete && package.byteCount == stats.byteCount)
        for file in manifest.files {
            let data = try Data(contentsOf: recorder.directory.appending(path: file.name))
            #expect(data.count == file.bytes)
            #expect(file.sha256 == SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined())
        }
    }

    @Test func marksAnOpenRecordingAsIncompleteAndIgnoresLateFrames() async throws {
        let root = Fixtures.temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: root) }
        let recorder = CaptureRecorder(root: root, manifest: Fixtures.manifest())
        try await recorder.record(Fixtures.frame(at: 1, withDepth: true))
        #expect(try manifest(in: recorder.directory).complete == false)

        _ = try await recorder.finish()
        try await recorder.record(Fixtures.frame(at: 2, withDepth: true))

        #expect(await recorder.stats.frameCount == 1)
    }

    @Test func leavesNothingBehindWithoutFrames() async throws {
        let root = Fixtures.temporaryDirectory()
        let recorder = CaptureRecorder(root: root, manifest: Fixtures.manifest())

        let stats = try await recorder.finish()

        #expect(stats.frameCount == 0)
        #expect(!FileManager.default.fileExists(atPath: root.path))
    }

    @Test func zipsAPackageForSharing() async throws {
        let root = Fixtures.temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: root) }
        let (recorder, _) = try await record(in: root)

        let archive = try await PackageArchiver.archive(recorder.directory)
        defer { try? FileManager.default.removeItem(at: archive) }

        #expect(archive.pathExtension == "bwscan")
        #expect(try Data(contentsOf: archive).prefix(2) == Data("PK".utf8))
    }

    private func sampleCount(of track: AVAssetTrack, in asset: AVAsset) throws -> Int {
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
}
