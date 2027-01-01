import Foundation
import Testing
@testable import Blocwerk

/// The recovery gives up only what a broken video explains, and keeps what was there before.
struct RecoverySafetyTests {
    /// The encoder refuses the first frames of every piece, so each file starts later than it was opened. After a crash
    /// the manifest knows only the first piece.
    @Test(arguments: [false, true])
    func aRefusedFirstFrameCostsNoOtherFrame(afterCrash: Bool) async throws {
        let (root, later) = (Fixtures.temporaryDirectory(), Fixtures.temporaryDirectory())
        defer {
            try? FileManager.default.removeItem(at: root)
            try? FileManager.default.removeItem(at: later)
        }
        let recorder = CaptureRecorder(
            root: root, manifest: Fixtures.manifest(), pieceDuration: 2,
            makeVideo: { LateVideo(try VideoWriter(url: $0, width: $1, height: $2), refusing: 3) })
        // The refused frames are offered once; the others until the encoder takes them.
        var early: Data?
        for index in 0..<55 {
            let time = Double(index) / 10
            let isRefused = [0, 1, 2, 20, 21, 22, 40, 41, 42].contains(index)
            if isRefused {
                #expect(try await recorder.record(RecoveryKit.frame(at: time)) == false)
            } else {
                try await RecoveryKit.recordTaken(recorder, at: time)
            }
            early = try early ?? Data(contentsOf: recorder.directory.appending(path: CaptureManifest.fileName))
        }
        try await recorder.pause()
        let recorded = await recorder.manifest
        #expect(recorded.frames.count == 46 && recorded.segments[0].videos.count == 3)
        let package = try RecoveryKit.copy(recorder.directory, to: later)
        if afterCrash {
            try #require(early).write(to: package.appending(path: CaptureManifest.fileName))
        }

        #expect(await PackageRecovery(root: later, pieceDuration: 2).recoverAll().count == 1)

        let manifest = try RecoveryKit.manifest(in: package)
        #expect(manifest.frames == recorded.frames)
        #expect(manifest.recovery?.framesDropped == 0)
        let (starts, were) = (manifest.segments[0].videos, recorded.segments[0].videos)
        #expect(starts.map(\.file) == were.map(\.file))
        #expect(zip(starts, were).allSatisfy { abs($0.startTime - $1.startTime) < 0.002 })
        try await RecoveryKit.expectFramesAsDecoded(manifest, in: package)
    }

    @Test func aVideoThatCannotBeReadNowIsTriedAgainLater() async throws {
        let (package, recorded) = try await brokenCopy()
        defer { try? FileManager.default.removeItem(at: package.deletingLastPathComponent()) }
        let video = package.appending(path: "video/seg0-000.mov").path(percentEncoded: false)
        try FileManager.default.setAttributes([.posixPermissions: 0], ofItemAtPath: video)
        let recovery = PackageRecovery(root: package.deletingLastPathComponent(), pieceDuration: 6)

        #expect(await recovery.recoverAll().isEmpty)
        #expect(try RecoveryKit.manifest(in: package).isComplete == false)
        #expect(FileManager.default.fileExists(atPath: package.appending(path: FrameJournal.fileName).path))

        try FileManager.default.setAttributes([.posixPermissions: 0o644], ofItemAtPath: video)
        #expect(await recovery.recoverAll().count == 1)
        let manifest = try RecoveryKit.manifest(in: package)
        #expect(manifest.frames.filter { $0.t < 6 } == recorded.frames.filter { $0.t < 6 })
    }

    /// A closed video holds all its frames. One with fewer is not explained by a break.
    @Test func aClosedVideoWithFewerFramesThanListedStopsTheRecovery() async throws {
        let (package, _) = try await brokenCopy()
        defer { try? FileManager.default.removeItem(at: package.deletingLastPathComponent()) }
        // The last piece is closed too, and shorter.
        let (first, last) = (package.appending(path: "video/seg0-000.mov"), package.appending(path: "video/seg1-000.mov"))
        try FileManager.default.removeItem(at: first)
        try FileManager.default.copyItem(at: last, to: first)

        let recovered = await PackageRecovery(root: package.deletingLastPathComponent(), pieceDuration: 6).recoverAll()

        #expect(recovered.isEmpty)
        #expect(try RecoveryKit.manifest(in: package).isComplete == false)
    }

    /// More than the last seconds gone: here the whole first piece.
    @Test func aLostVideoOfMoreThanAFragmentStopsTheRecovery() async throws {
        let (root, later) = (Fixtures.temporaryDirectory(), Fixtures.temporaryDirectory())
        defer {
            try? FileManager.default.removeItem(at: root)
            try? FileManager.default.removeItem(at: later)
        }
        let recorder = CaptureRecorder(root: root, manifest: Fixtures.manifest())
        for index in 0...16 {
            try await RecoveryKit.recordTaken(recorder, at: Double(index) / 2)
        }
        try await recorder.pause()
        let package = try RecoveryKit.copy(recorder.directory, to: later)
        try FileManager.default.removeItem(at: package.appending(path: CaptureRecorder.videoName))

        #expect(await PackageRecovery(root: later).recoverAll().isEmpty)
    }

    @Test func theListsFromBeforeStayInTheFolderButLeaveItNowhere() async throws {
        let (package, recorded) = try await brokenCopy()
        defer { try? FileManager.default.removeItem(at: package.deletingLastPathComponent()) }
        let before = try Data(contentsOf: package.appending(path: CaptureManifest.fileName))

        _ = await PackageRecovery(root: package.deletingLastPathComponent(), pieceDuration: 6).recoverAll()

        #expect(try Data(contentsOf: package.appending(path: RecoveryBackup.manifestName)) == before)
        let journal = JournalReader.frames(at: package.appending(path: RecoveryBackup.journalName))
        #expect(journal?.compactMap(\.self) == recorded.frames)
        let hidden = [RecoveryBackup.manifestName, RecoveryBackup.journalName]
        #expect(try PackageArchiver.entryNames(in: package).allSatisfy { !hidden.contains($0) })
        #expect(try ScanUploadPackage.read(package).files.keys.allSatisfy { !hidden.contains($0) })

        RecoveryBackup.remove(from: package)
        #expect(hidden.allSatisfy { !FileManager.default.fileExists(atPath: package.appending(path: $0).path) })
    }

    @Test func aFileSaysWhetherItWasClosed() async throws {
        let (package, _) = try await brokenCopy()
        defer { try? FileManager.default.removeItem(at: package.deletingLastPathComponent()) }
        let empty = package.appending(path: "video/empty.mov")
        try Data().write(to: empty)

        #expect(try VideoFileState.of(package.appending(path: "video/seg0-000.mov")) == .closed)
        #expect(try VideoFileState.of(package.appending(path: "video/seg0-001.mov")) == .cutOff)
        #expect(try VideoFileState.of(package.appending(path: "video/seg1-000.mov")) == .closed)
        #expect(try VideoFileState.of(empty) == .noIndex)
        #expect(try VideoFileState.of(package.appending(path: "video/none.mov")) == .noIndex)
    }

    /// Three pieces, the middle one broken, as the app leaves them when it ends.
    private func brokenCopy() async throws -> (URL, CaptureManifest) {
        let root = Fixtures.temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: root) }
        let recorder = try await RecoveryKit.brokenInTheMiddle(in: root)
        return (
            try RecoveryKit.copy(recorder.directory, to: Fixtures.temporaryDirectory()), await recorder.manifest)
    }
}
