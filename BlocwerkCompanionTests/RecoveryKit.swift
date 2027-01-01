import AVFoundation
import CryptoKit
import Foundation
import Testing
@testable import Blocwerk

/// Recordings for the tests of the recovery, and what a recovered package has to be.
enum RecoveryKit {
    static func brokenInTheMiddle(in root: URL) async throws -> CaptureRecorder {
        let failures = Recorder<VideoFailure>()
        let recorder = CaptureRecorder(
            root: root, manifest: Fixtures.manifest(), pieceDuration: 6, videoBroke: { _ = failures.add($0) })
        // The second piece starts at 6 s and puts a fragment on disk after 5 s; the frames after that are lost.
        for time in stride(from: 0.0, through: 11.8, by: 0.2) {
            try await recordTaken(recorder, at: time)
        }
        // Times that go back break the writer; each is another one, as in a real recording.
        var time = 11.8
        while failures.all.isEmpty, time > 11.7 {
            time -= 0.001
            _ = try? await recorder.record(frame(at: time))
            try await Task.sleep(for: .milliseconds(20))
        }
        try #require(failures.all.count == 1)
        for time in stride(from: 13.0, through: 14, by: 0.2) {
            try await recordTaken(recorder, at: time)
        }
        try await recorder.pause()
        return recorder
    }

    static func recordTaken(_ recorder: CaptureRecorder, at time: Double) async throws {
        try #require(await waits { (try? await recorder.record(frame(at: time))) == true })
    }

    /// Each frame's confidence map is its own: the time in milliseconds, in base 3.
    static func frame(at time: Double) throws -> FrameSample {
        var sample = try Fixtures.frame(at: time, withDepth: true)
        var rest = Int((time * 1000).rounded())
        let digits = (0..<15).map { _ in
            defer { rest /= 3 }
            return UInt8(rest % 3)
        }
        let depth = try #require(sample.depth?.depth)
        sample.depth = DepthSample(
            depth: depth, confidence: PlaneData(width: 5, height: 3, format: .uint8Confidence, bytes: Data(digits)))
        return sample
    }

    static func copy(_ directory: URL, to root: URL) throws -> URL {
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        let target = root.appending(path: directory.lastPathComponent, directoryHint: .isDirectory)
        try FileManager.default.copyItem(at: directory, to: target)
        return target
    }

    static func manifest(in package: URL) throws -> CaptureManifest {
        try #require(PackageRecovery.manifest(in: PackageWriter(directory: package)))
    }

    /// The content of each frame's confidence map, by the frame's time.
    static func maps(of manifest: CaptureManifest, in package: URL) throws -> [TimeInterval: Data] {
        let maps = try manifest.depth.map { ($0.t, try Data(contentsOf: package.appending(path: $0.confidenceFile))) }
        #expect(Set(maps.map(\.1)).count == maps.count)
        return Dictionary(uniqueKeysWithValues: maps)
    }

    static func expectDepthFits(
        _ manifest: CaptureManifest, in package: URL, maps: [TimeInterval: Data]
    ) throws {
        #expect(manifest.depth.map(\.t) == manifest.frames.map(\.t))
        for entry in manifest.depth {
            let index = try #require(DepthRenumbering.frameIndex(entry.file))
            #expect(DepthRenumbering.frameIndex(entry.confidenceFile) == index)
            #expect(manifest.frames[index].t == entry.t && manifest.frames[index].segment == entry.segment)
            #expect(try Data(contentsOf: package.appending(path: entry.confidenceFile)) == maps[entry.t])
        }
    }

    /// Decodes every video, as the server's reader does, and counts.
    static func expectFramesAsDecoded(_ manifest: CaptureManifest, in package: URL) async throws {
        let videos = manifest.segments.flatMap(\.videos)
        for (number, video) in videos.enumerated() {
            let end = number + 1 < videos.count ? videos[number + 1].startTime : .infinity
            let listed = manifest.frames.filter { $0.t >= video.startTime && $0.t < end }.count
            #expect(try await decodedFrames(package.appending(path: video.file)) == listed, "\(video.file)")
        }
    }

    static func decodedFrames(_ url: URL) async throws -> Int {
        let asset = AVURLAsset(url: url)
        let track = try #require(try await asset.loadTracks(withMediaType: .video).first)
        let reader = try AVAssetReader(asset: asset)
        // Apple's reader makes up a picture for an empty start; ffmpeg, which the server uses, does not.
        let filled = try #require(try await track.load(.segments).first { !$0.isEmpty })
        reader.timeRange = CMTimeRange(start: filled.timeMapping.target.start, duration: .positiveInfinity)
        let output = AVAssetReaderTrackOutput(
            track: track,
            outputSettings: [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_420YpCbCr8BiPlanarFullRange])
        reader.add(output)
        #expect(reader.startReading())
        var count = 0
        while let buffer = output.copyNextSampleBuffer() {
            count += CMSampleBufferGetImageBuffer(buffer) == nil ? 0 : 1
        }
        return count
    }

    static func expectFilesMatch(_ manifest: CaptureManifest, in package: URL) throws {
        let used = manifest.segments.flatMap(\.videos).map(\.file)
            + manifest.depth.flatMap { [$0.file, $0.confidenceFile] }
        #expect(Set(manifest.files.map(\.name)).subtracting(["photos/a.jpg"]) == Set(used))
        for file in manifest.files {
            let data = try Data(contentsOf: package.appending(path: file.name))
            #expect(data.count == file.bytes)
            #expect(file.sha256 == SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined())
        }
    }
}
