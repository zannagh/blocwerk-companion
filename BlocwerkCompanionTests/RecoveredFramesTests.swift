import AVFoundation
import CryptoKit
import Foundation
import Testing
@testable import Blocwerk

/// A recovered package lists for each video exactly the frames a decoder gets out of it, and the number in a depth
/// map's name is its frame's place in the whole list: what the 3D computation on the server goes by.
struct RecoveredFramesTests {
    /// Three pieces, the middle one broken by the real writer; the app ends before Finish.
    @Test func aBrokenPieceInTheMiddleKeepsFramesAndDepthTogether() async throws {
        let (root, later) = (Fixtures.temporaryDirectory(), Fixtures.temporaryDirectory())
        defer {
            try? FileManager.default.removeItem(at: root)
            try? FileManager.default.removeItem(at: later)
        }
        let recorder = try await brokenInTheMiddle(in: root)
        let recorded = await recorder.manifest
        let package = try Self.copy(recorder.directory, to: later)
        let maps = try Self.maps(of: recorded, in: package)

        #expect(await PackageRecovery(root: later, pieceDuration: 6).recoverAll().count == 1)

        let manifest = try Self.manifest(in: package)
        #expect(manifest.segments.map { $0.videos.map(\.file) } == [
            ["video/seg0-000.mov", "video/seg0-001.mov"], ["video/seg1-000.mov"],
        ])
        let dropped = recorded.frames.count - manifest.frames.count
        #expect(dropped > 0 && manifest.recovery?.framesDropped == dropped)
        try await Self.expectFramesAsDecoded(manifest, in: package)
        try Self.expectDepthFits(manifest, in: package, maps: maps)
        // Maps behind the gap moved; those before it kept their names.
        #expect(manifest.depth.first?.file == "depth/f000000.png")
        #expect(manifest.depth.last?.file.hasPrefix("depth/r1-f") == true)
        try Self.expectFilesMatch(manifest, in: package)
        // Right now: another pass leaves it alone.
        #expect(await PackageRecovery(root: later).recoverAll().isEmpty)
        _ = try? await recorder.finish()
    }

    @Test func aPackageAnOlderBuildRecoveredWronglyIsMendedOnce() async throws {
        let root = Fixtures.temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: root) }
        let (package, right) = try await complete(in: root)
        let maps = try Self.maps(of: right, in: package)
        try Self.makeWrong(right, in: package)

        #expect(await PackageRecovery(root: root, hasUpload: { _ in false }).recoverAll().count == 1)

        let mended = try Self.manifest(in: package)
        #expect(mended.frames == right.frames)
        #expect(mended.segments == right.segments)
        #expect(mended.recovery?.framesDropped == 4)
        #expect(mended.files.contains { $0.name == "photos/a.jpg" })
        try Self.expectDepthFits(mended, in: package, maps: maps)
        try Self.expectFilesMatch(mended, in: package)
        try await Self.expectFramesAsDecoded(mended, in: package)

        let data = try Data(contentsOf: package.appending(path: CaptureManifest.fileName))
        #expect(await PackageRecovery(root: root, hasUpload: { _ in false }).recoverAll().isEmpty)
        #expect(try Data(contentsOf: package.appending(path: CaptureManifest.fileName)) == data)
    }

    /// The server keeps the manifest it was sent. And a video that cannot be read is no reason to give up its frames.
    @Test(arguments: [true, false])
    func aPackageBeingUploadedOrWithAnUnreadableVideoIsLeftAlone(isUploaded: Bool) async throws {
        let root = Fixtures.temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: root) }
        let (package, right) = try await complete(in: root)
        try Self.makeWrong(right, in: package)
        if !isUploaded {
            try Data([0]).write(to: package.appending(path: "video/seg0-000.mov"))
        }
        let before = try Data(contentsOf: package.appending(path: CaptureManifest.fileName))

        #expect(await PackageRecovery(root: root, hasUpload: { _ in isUploaded }).recoverAll().isEmpty)

        #expect(try Data(contentsOf: package.appending(path: CaptureManifest.fileName)) == before)
    }

    private func brokenInTheMiddle(in root: URL) async throws -> CaptureRecorder {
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
            _ = try? await recorder.record(Self.frame(at: time))
            try await Task.sleep(for: .milliseconds(20))
        }
        try #require(failures.all.count == 1)
        for time in stride(from: 13.0, through: 14, by: 0.2) {
            try await recordTaken(recorder, at: time)
        }
        try await recorder.pause()
        return recorder
    }

    /// Two segments, closed as they should be.
    private func complete(in root: URL) async throws -> (URL, CaptureManifest) {
        let recorder = CaptureRecorder(root: root, manifest: Fixtures.manifest())
        for start in [0.0, 5] {
            await recorder.resume(SegmentPlan())
            for index in 0..<6 {
                try await recordTaken(recorder, at: start + Double(index) / 10)
            }
            try await recorder.pause()
        }
        _ = try await recorder.finish()
        return (recorder.directory, try Self.manifest(in: recorder.directory))
    }

    private func recordTaken(_ recorder: CaptureRecorder, at time: Double) async throws {
        try #require(await waits { (try? await recorder.record(Self.frame(at: time))) == true })
    }

    /// Each frame's confidence map is its own: the time in milliseconds, in base 3.
    private static func frame(at time: Double) throws -> FrameSample {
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

    /// As older builds left it: the frame after the first video's last one is listed, and the maps behind it have the
    /// numbers they were recorded with, three more frames having been left out.
    private static func makeWrong(_ right: CaptureManifest, in package: URL) throws {
        var wrong = right
        let first = right.frames.filter { $0.segment == 0 }.count
        var extra = right.frames[first - 1]
        extra.t += 0.1
        wrong.frames.insert(extra, at: first)
        wrong.segments[0].endTime = extra.t
        for index in wrong.depth.indices.reversed() where wrong.depth[index].segment == 1 {
            let (old, new) = (String(format: "f%06d.png", index), String(format: "f%06d.png", index + 4))
            for folder in ["depth", "confidence"] {
                try FileManager.default.moveItem(
                    at: package.appending(path: "\(folder)/\(old)"), to: package.appending(path: "\(folder)/\(new)"))
                let file = try #require(wrong.files.firstIndex { $0.name == "\(folder)/\(old)" })
                wrong.files[file].name = "\(folder)/\(new)"
            }
            wrong.depth[index].file = "depth/\(new)"
            wrong.depth[index].confidenceFile = "confidence/\(new)"
        }
        wrong.recovery = RecoveryInfo(recoveredAt: Date(), meshMissing: true, framesFromJournal: 16, framesDropped: 3)
        let writer = PackageWriter(directory: package)
        try writer.createDirectories(["photos"])
        wrong.files.append(try writer.write(Data([1, 2, 3]), to: "photos/a.jpg"))
        try writer.write(CaptureManifest.encoder().encode(wrong), to: CaptureManifest.fileName)
    }

    private static func copy(_ directory: URL, to root: URL) throws -> URL {
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        let target = root.appending(path: directory.lastPathComponent, directoryHint: .isDirectory)
        try FileManager.default.copyItem(at: directory, to: target)
        return target
    }

    private static func manifest(in package: URL) throws -> CaptureManifest {
        try #require(PackageRecovery.manifest(in: PackageWriter(directory: package)))
    }

    /// The content of each frame's confidence map, by the frame's time.
    private static func maps(of manifest: CaptureManifest, in package: URL) throws -> [TimeInterval: Data] {
        let maps = try manifest.depth.map { ($0.t, try Data(contentsOf: package.appending(path: $0.confidenceFile))) }
        #expect(Set(maps.map(\.1)).count == maps.count)
        return Dictionary(uniqueKeysWithValues: maps)
    }

    private static func expectDepthFits(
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
    private static func expectFramesAsDecoded(_ manifest: CaptureManifest, in package: URL) async throws {
        let videos = manifest.segments.flatMap(\.videos)
        for (number, video) in videos.enumerated() {
            let end = number + 1 < videos.count ? videos[number + 1].startTime : .infinity
            let listed = manifest.frames.filter { $0.t >= video.startTime && $0.t < end }.count
            #expect(try await decodedFrames(package.appending(path: video.file)) == listed, "\(video.file)")
        }
    }

    private static func decodedFrames(_ url: URL) async throws -> Int {
        let asset = AVURLAsset(url: url)
        let track = try #require(try await asset.loadTracks(withMediaType: .video).first)
        let reader = try AVAssetReader(asset: asset)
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

    private static func expectFilesMatch(_ manifest: CaptureManifest, in package: URL) throws {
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
