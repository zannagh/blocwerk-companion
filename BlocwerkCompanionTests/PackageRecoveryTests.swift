import CryptoKit
import Foundation
import Testing
@testable import Blocwerk

struct PackageRecoveryTests {
    private func record(_ recorder: CaptureRecorder, from start: Double, count: Int) async throws {
        for index in 0..<count {
            try await recorder.record(Fixtures.frame(at: start + Double(index) / 30, withDepth: index % 2 == 0))
            try await Task.sleep(for: .milliseconds(33))
        }
    }

    /// Two segments, paused after the second: what is on disk when iOS ends a paused app.
    private func pausedRecording(in root: URL) async throws -> CaptureRecorder {
        let recorder = CaptureRecorder(root: root, manifest: Fixtures.manifest())
        try await record(recorder, from: 10, count: 5)
        try await recorder.pause()
        await recorder.resume(SegmentPlan())
        try await record(recorder, from: 20, count: 4)
        try await recorder.pause()
        return recorder
    }

    /// The files as the next launch finds them: no recorder writes to the copy.
    private func copy(_ directory: URL, to root: URL) throws -> URL {
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        let target = root.appending(path: directory.lastPathComponent, directoryHint: .isDirectory)
        try FileManager.default.copyItem(at: directory, to: target)
        return target
    }

    private func manifest(in directory: URL) throws -> CaptureManifest {
        let data = try Data(contentsOf: directory.appending(path: CaptureManifest.fileName))
        return try CaptureManifest.decoder().decode(CaptureManifest.self, from: data)
    }

    private func appendToJournal(_ text: String, in directory: URL) throws {
        let handle = try FileHandle(forWritingTo: directory.appending(path: FrameJournal.fileName))
        defer { try? handle.close() }
        try handle.seekToEnd()
        try handle.write(contentsOf: Data(text.utf8))
    }

    @Test func finalisesAPausedRecordingFromTheJournal() async throws {
        let root = Fixtures.temporaryDirectory()
        let later = Fixtures.temporaryDirectory()
        defer {
            try? FileManager.default.removeItem(at: root)
            try? FileManager.default.removeItem(at: later)
        }
        let recorder = try await pausedRecording(in: root)
        let recorded = await recorder.manifest
        let package = try copy(recorder.directory, to: later)
        // The app ended while writing the next line.
        try appendToJournal("{\"t\":21,\"segm", in: package)

        let recovered = await PackageRecovery(root: later).recoverAll()

        let manifest = try manifest(in: package)
        #expect(recovered.map(\.lastPathComponent) == [package.lastPathComponent])
        #expect(manifest.isComplete)
        #expect(manifest.frames == recorded.frames)
        #expect(manifest.segments.map(\.id) == [0, 1])
        #expect(manifest.segments.map(\.videos) == recorded.segments.map(\.videos))
        #expect(manifest.segments.map(\.startTime) == recorded.segments.map(\.startTime))
        #expect(manifest.depth == recorded.depth)
        #expect(manifest.mesh == nil)
        #expect(manifest.recovery?.meshMissing == true)
        #expect(manifest.recovery?.framesFromJournal == recorded.frames.count)
        #expect(manifest.recovery?.framesDropped == 0)
        #expect(!FileManager.default.fileExists(atPath: package.appending(path: FrameJournal.fileName).path))
        try expectFilesMatch(manifest, in: package)
        let listed = try #require(try PackageStore(root: later).packages().first)
        #expect(listed.isComplete && listed.recovery?.meshMissing == true)
        #expect(listed.frameCount == recorded.frames.count)
    }

    @Test func twoPassesAtOnceKeepEveryFrame() async throws {
        let root = Fixtures.temporaryDirectory()
        let later = Fixtures.temporaryDirectory()
        defer {
            try? FileManager.default.removeItem(at: root)
            try? FileManager.default.removeItem(at: later)
        }
        let recorder = try await pausedRecording(in: root)
        let recorded = await recorder.manifest
        let package = try copy(recorder.directory, to: later)

        async let atLaunch = PackageRecovery(root: later).recoverAll()
        async let fromSavedScans = PackageRecovery(root: later).recoverAll()
        let results = await [atLaunch, fromSavedScans]

        let manifest = try manifest(in: package)
        #expect(results.contains { $0.map(\.lastPathComponent) == [package.lastPathComponent] })
        #expect(manifest.frames == recorded.frames)
        #expect(manifest.depth == recorded.depth)
        #expect(manifest.recovery?.framesFromJournal == recorded.frames.count)
        try expectFilesMatch(manifest, in: package)
    }

    @Test func leavesAnOpenRecordingAlone() async throws {
        let root = Fixtures.temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: root) }
        let recorder = CaptureRecorder(root: root, manifest: Fixtures.manifest())
        try await record(recorder, from: 1, count: 3)

        let recovered = await PackageRecovery(root: root).recoverAll()

        #expect(recovered.isEmpty)
        #expect(try manifest(in: recorder.directory).isComplete == false)
        #expect(FileManager.default.fileExists(atPath: recorder.directory.appending(path: FrameJournal.fileName).path))
        _ = try await recorder.finish()
        #expect(try manifest(in: recorder.directory).recovery == nil)
    }

    @Test func dropsFramesWhoseVideoIsMissing() async throws {
        let root = Fixtures.temporaryDirectory()
        let later = Fixtures.temporaryDirectory()
        defer {
            try? FileManager.default.removeItem(at: root)
            try? FileManager.default.removeItem(at: later)
        }
        let recorder = try await pausedRecording(in: root)
        await recorder.resume(SegmentPlan())
        // The third segment's video is still open when the files are copied.
        try await record(recorder, from: 30, count: 4)
        let recorded = await recorder.manifest
        let package = try copy(recorder.directory, to: later)
        try FileManager.default.removeItem(at: package.appending(path: "video/seg0-000.mov"))

        _ = await PackageRecovery(root: later).recoverAll()

        let manifest = try manifest(in: package)
        #expect(manifest.isComplete)
        #expect(manifest.segments.map(\.id).first == 1)
        #expect(manifest.frames.allSatisfy { $0.segment != 0 })
        #expect(manifest.frames.filter { $0.segment == 1 } == recorded.frames.filter { $0.segment == 1 })
        #expect(manifest.depth.allSatisfy { $0.segment != 0 })
        #expect(manifest.recovery?.framesDropped == recorded.frames.count - manifest.frames.count)
        #expect(manifest.frames.allSatisfy { frame in manifest.segments.contains { $0.id == frame.segment } })
        try expectFilesMatch(manifest, in: package)
        _ = try await recorder.finish()
    }

    @Test func leavesAPackageWithoutFramesAlone() async throws {
        let root = Fixtures.temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: root) }
        let package = PackageWriter(directory: root.appending(path: UUID().uuidString, directoryHint: .isDirectory))
        try package.createDirectories(["video", "depth", "confidence"])
        try package.write(CaptureManifest.encoder().encode(Fixtures.manifest()), to: CaptureManifest.fileName)
        try package.write(Data(), to: FrameJournal.fileName)

        let recovered = await PackageRecovery(root: root).recoverAll()

        #expect(recovered.isEmpty)
        #expect(try manifest(in: package.directory) == Fixtures.manifest())
    }

    @Test func decodesAManifestFromBeforeRecovery() throws {
        var old = Fixtures.filledManifest()
        old.capture = CaptureSettings()
        var object = try #require(
            try JSONSerialization.jsonObject(with: CaptureManifest.encoder().encode(old)) as? [String: Any])
        object.removeValue(forKey: "recovery")
        let data = try JSONSerialization.data(withJSONObject: object)

        let decoded = try CaptureManifest.decoder().decode(CaptureManifest.self, from: data)

        #expect(decoded.recovery == nil)
        #expect(decoded.frames == old.frames && decoded.capture == old.capture)
    }

    @Test func readsTheFrameIndexOfADepthFile() {
        #expect(DepthRebuilder.frameIndex("f000012.png") == 12)
        #expect(DepthRebuilder.frameIndex("f000012.tmp") == nil)
        #expect(DepthRebuilder.frameIndex(".DS_Store") == nil)
    }

    private func expectFilesMatch(_ manifest: CaptureManifest, in directory: URL) throws {
        let names = Set(manifest.files.map(\.name))
        let expected = manifest.segments.flatMap(\.videos).map(\.file)
            + manifest.depth.map(\.file) + manifest.depth.map(\.confidenceFile)
        #expect(names == Set(expected))
        for file in manifest.files {
            let data = try Data(contentsOf: directory.appending(path: file.name))
            #expect(data.count == file.bytes)
            #expect(file.sha256 == SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined())
        }
    }
}
