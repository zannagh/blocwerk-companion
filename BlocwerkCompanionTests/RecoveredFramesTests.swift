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
        let recorder = try await RecoveryKit.brokenInTheMiddle(in: root)
        let recorded = await recorder.manifest
        let package = try RecoveryKit.copy(recorder.directory, to: later)
        let maps = try RecoveryKit.maps(of: recorded, in: package)

        #expect(await PackageRecovery(root: later, pieceDuration: 6).recoverAll().count == 1)

        let manifest = try RecoveryKit.manifest(in: package)
        #expect(manifest.segments.map { $0.videos.map(\.file) } == [
            ["video/seg0-000.mov", "video/seg0-001.mov"], ["video/seg1-000.mov"],
        ])
        let dropped = recorded.frames.count - manifest.frames.count
        #expect(dropped > 0 && manifest.recovery?.framesDropped == dropped)
        try await RecoveryKit.expectFramesAsDecoded(manifest, in: package)
        try RecoveryKit.expectDepthFits(manifest, in: package, maps: maps)
        // Maps behind the gap moved; those before it kept their names.
        #expect(manifest.depth.first?.file == "depth/f000000.png")
        #expect(manifest.depth.last?.file.hasPrefix("depth/r1-f") == true)
        try RecoveryKit.expectFilesMatch(manifest, in: package)
        // Right now: another pass leaves it alone.
        #expect(await PackageRecovery(root: later).recoverAll().isEmpty)
        _ = try? await recorder.finish()
    }

    @Test func aPackageAnOlderBuildRecoveredWronglyIsMendedOnce() async throws {
        let root = Fixtures.temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: root) }
        let (package, right) = try await recovered(in: root)
        let maps = try RecoveryKit.maps(of: right, in: package)
        try Self.makeWrong(right, in: package)
        let wrong = try Data(contentsOf: package.appending(path: CaptureManifest.fileName))

        #expect(await PackageRecovery(root: root, hasUpload: { _ in false }).recoverAll().count == 1)

        let mended = try RecoveryKit.manifest(in: package)
        #expect(mended.frames == right.frames)
        #expect(mended.segments == right.segments)
        #expect(mended.recovery?.framesDropped == 4)
        #expect(mended.files.contains { $0.name == "photos/a.jpg" })
        try RecoveryKit.expectDepthFits(mended, in: package, maps: maps)
        try RecoveryKit.expectFilesMatch(mended, in: package)
        try await RecoveryKit.expectFramesAsDecoded(mended, in: package)
        #expect(try Data(contentsOf: package.appending(path: RecoveryBackup.manifestName)) == wrong)

        let data = try Data(contentsOf: package.appending(path: CaptureManifest.fileName))
        #expect(await PackageRecovery(root: root, hasUpload: { _ in false }).recoverAll().isEmpty)
        #expect(try Data(contentsOf: package.appending(path: CaptureManifest.fileName)) == data)
    }

    /// An upload goes on with the manifest the server was sent. An unreadable video, or more frames too many than older
    /// builds left, is no reason to give frames up.
    @Test(arguments: ["uploaded", "unreadable", "farTooMany"])
    func aPackageIsLeftAloneWhen(_ reason: String) async throws {
        let root = Fixtures.temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: root) }
        let (package, right) = try await recovered(in: root)
        try Self.makeWrong(right, in: package, extra: reason == "farTooMany" ? 4 : 1)
        if reason == "unreadable" {
            try Data([0]).write(to: package.appending(path: "video/seg0-000.mov"))
        }
        let before = try Data(contentsOf: package.appending(path: CaptureManifest.fileName))

        let recovery = PackageRecovery(root: root, hasUpload: { _ in reason == "uploaded" })
        #expect(await recovery.recoverAll().isEmpty)

        #expect(try Data(contentsOf: package.appending(path: CaptureManifest.fileName)) == before)
    }

    /// An upload that starts now reads the package as mended, whatever the list of scans got to.
    @Test func aWrongPackageIsMendedBeforeItsUploadStarts() async throws {
        let root = Fixtures.temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: root) }
        let (package, right) = try await recovered(in: root)
        try Self.makeWrong(right, in: package)

        await PackageRecovery.mendBeforeUpload(package)

        #expect(try RecoveryKit.manifest(in: package).frames == right.frames)
        #expect(try ScanUploadPackage.read(package).files.count == right.files.count + 1)
    }

    /// A recording with a broken video in the middle, recovered as it should be.
    private func recovered(in root: URL) async throws -> (URL, CaptureManifest) {
        let recorder = try await RecoveryKit.brokenInTheMiddle(in: root)
        _ = try await recorder.finish()
        let right = try RecoveryKit.manifest(in: recorder.directory)
        try #require(right.isComplete)
        RecoveryBackup.remove(from: recorder.directory)
        return (recorder.directory, right)
    }

    /// As older builds left it: the frame after the broken video's last one is listed, and the maps behind it have the
    /// numbers they were recorded with, three more frames having been left out.
    private static func makeWrong(_ right: CaptureManifest, in package: URL, extra count: Int = 1) throws {
        var wrong = right
        let first = right.frames.filter { $0.segment == 0 }.count
        for number in 1...count {
            var extra = right.frames[first - 1]
            extra.t += 0.2 * Double(number)
            wrong.frames.insert(extra, at: first + number - 1)
            wrong.segments[0].endTime = extra.t
        }
        for index in wrong.depth.indices where wrong.depth[index].segment == 1 {
            let name = String(format: "f%06d.png", index + 4)
            for (folder, old) in [("depth", right.depth[index].file), ("confidence", right.depth[index].confidenceFile)] {
                let new = package.appending(path: "\(folder)/\(name)")
                try? FileManager.default.removeItem(at: new)
                try FileManager.default.moveItem(at: package.appending(path: old), to: new)
                let file = try #require(wrong.files.firstIndex { $0.name == old })
                wrong.files[file].name = "\(folder)/\(name)"
            }
            wrong.depth[index].file = "depth/\(name)"
            wrong.depth[index].confidenceFile = "confidence/\(name)"
        }
        wrong.recovery?.framesDropped = 3
        let writer = PackageWriter(directory: package)
        try writer.createDirectories(["photos"])
        wrong.files.append(try writer.write(Data([1, 2, 3]), to: "photos/a.jpg"))
        try writer.write(CaptureManifest.encoder().encode(wrong), to: CaptureManifest.fileName)
    }
}
