import CryptoKit
import Foundation
import Testing
import UIKit
@testable import Blocwerk

/// Panel photos put into a saved scan before its upload: copied to `photos/`, listed with size and hash, each with
/// its panel or none, replaced when chosen again, safe when the app ends half way, and kept under the size limit.
struct ScanPhotoAdderTests {
    private func photo(_ bytes: [UInt8], cell: PanelCell?) throws -> ScanPhotoSource {
        let url = FileManager.default.temporaryDirectory.appending(path: "panel-\(UUID().uuidString).jpg")
        try Data(bytes).write(to: url)
        return ScanPhotoSource(url: url, cell: cell)
    }

    private func manifest(_ folder: URL) throws -> CaptureManifest {
        try CaptureManifest.decoder().decode(CaptureManifest.self, from: Data(contentsOf: folder.appending(path: "manifest.json")))
    }

    /// The listed photo names, in order.
    private func listed(_ folder: URL) throws -> [String] {
        try manifest(folder).files.map(\.name).filter { $0.hasPrefix("photos/") }
    }

    /// The files in `photos/` on disk.
    private func onDisk(_ folder: URL) -> Set<String> {
        let names = (try? FileManager.default.contentsOfDirectory(atPath: folder.appending(path: "photos").path(percentEncoded: false))) ?? []
        return Set(names.map { "photos/\($0)" })
    }

    @Test func photosAreCopiedListedAndPlaced() throws {
        let folder = try ScanUploadKit.package()

        let count = try ScanPhotoAdder.set(
            [try photo([0xFF, 0xD8, 1, 2, 3], cell: PanelCell(col: 1, row: -2)), try photo([0xFF, 0xD8, 9], cell: nil)], in: folder)

        let names = try listed(folder)
        #expect(count == 2 && names.count == 2)
        #expect(names[0].hasSuffix("-p01.jpg") && names[1].hasSuffix("-p02.jpg"))
        #expect(names.allSatisfy { $0.range(of: #"^photos/[A-Za-z0-9_-]{1,64}\.jpg$"#, options: .regularExpression) != nil })
        #expect(try manifest(folder).panelPhotos == [
            ManifestPanelPhoto(file: names[0], col: 1, row: -2), ManifestPanelPhoto(file: names[1], col: nil, row: nil),
        ])
        let entry = try #require(try manifest(folder).files.first { $0.name == names[0] })
        let sha = SHA256.hash(data: Data([0xFF, 0xD8, 1, 2, 3])).map { String(format: "%02x", $0) }.joined()
        #expect(entry.bytes == 5 && entry.sha256 == sha)
        #expect(try ScanUploadPackage.read(folder).files[names[1]]?.bytes == 3)
        #expect(onDisk(folder) == Set(names))
    }

    @Test func aPhotoWithoutAPanelLeavesColAndRowOutOfTheJSON() throws {
        let folder = try ScanUploadKit.package()

        try ScanPhotoAdder.set([try photo([1], cell: nil)], in: folder)

        let text = try String(contentsOf: folder.appending(path: "manifest.json"), encoding: .utf8)
        #expect(text.contains(#""panelPhotos":[{"file":"\#(try listed(folder)[0])"}]"#))
    }

    @Test func choosingAgainReplacesThePhotosAndNoneTakesThemOut() throws {
        let folder = try ScanUploadKit.package()
        let before = try manifest(folder).files.count
        try ScanPhotoAdder.set([try photo([1], cell: nil), try photo([2], cell: nil)], in: folder)

        try ScanPhotoAdder.set([try photo([3], cell: PanelCell(col: 0, row: 0))], in: folder)
        #expect(try listed(folder).count == 1)
        #expect(onDisk(folder) == Set(try listed(folder)))

        try ScanPhotoAdder.set([], in: folder)
        #expect(try manifest(folder).files.count == before)
        #expect(try manifest(folder).panelPhotos == nil)
        #expect(!FileManager.default.fileExists(atPath: folder.appending(path: "photos").path(percentEncoded: false)))
    }

    @Test func anAppEndedAfterTheNewPhotosKeepsTheOldChoiceAndRepairSweepsTheRest() throws {
        let folder = try ScanUploadKit.package()
        try ScanPhotoAdder.set([try photo([1], cell: nil)], in: folder)
        let before = try Data(contentsOf: folder.appending(path: "manifest.json"))

        #expect(throws: ScanPhotoAdder.Stop.afterPhotos) {
            try ScanPhotoAdder.set([try photo([2], cell: nil), try photo([3], cell: nil)], in: folder, stop: .afterPhotos)
        }

        #expect(try Data(contentsOf: folder.appending(path: "manifest.json")) == before)
        _ = try ScanUploadPackage.read(folder)
        #expect(onDisk(folder).count == 3)
        ScanPhotoAdder.repair(folder)
        #expect(onDisk(folder) == Set(try listed(folder)))
        _ = try ScanUploadPackage.read(folder)
    }

    @Test func anAppEndedAfterTheManifestHasTheNewChoiceAndRepairSweepsTheOld() throws {
        let folder = try ScanUploadKit.package()
        try ScanPhotoAdder.set([try photo([1], cell: nil)], in: folder)

        #expect(throws: ScanPhotoAdder.Stop.afterManifest) {
            try ScanPhotoAdder.set([try photo([2], cell: nil), try photo([3], cell: nil)], in: folder, stop: .afterManifest)
        }

        #expect(try listed(folder).count == 2)
        _ = try ScanUploadPackage.read(folder)
        ScanPhotoAdder.repair(folder)
        #expect(onDisk(folder) == Set(try listed(folder)))
    }

    @Test func aPhotoThatCannotBeReadLeavesTheScanAsItWas() throws {
        let folder = try ScanUploadKit.package()
        try ScanPhotoAdder.set([try photo([1], cell: nil)], in: folder)
        let before = try Data(contentsOf: folder.appending(path: "manifest.json"))
        let gone = ScanPhotoSource(url: FileManager.default.temporaryDirectory.appending(path: "gone-\(UUID().uuidString).jpg"), cell: nil)

        #expect(throws: (any Error).self) {
            try ScanPhotoAdder.set([try photo([2], cell: nil), gone], in: folder)
        }

        #expect(try Data(contentsOf: folder.appending(path: "manifest.json")) == before)
        _ = try ScanUploadPackage.read(folder)
    }

    @Test func atMostTwentyPhotosAndOnePerPanel() throws {
        let folder = try ScanUploadKit.package()
        let cell = PanelCell(col: 2, row: 0)
        let photos = try (0..<22).map { try photo([UInt8($0)], cell: $0 < 2 ? cell : nil) }

        let count = try ScanPhotoAdder.set(photos, in: folder)

        let entries = try #require(try manifest(folder).panelPhotos)
        #expect(count == 20)
        #expect(try listed(folder).count == 20)
        #expect(entries[0].col == 2 && entries[1].col == nil)
    }

    @Test func aPhotoOverTheLimitIsMadeSmallerOrRefused() throws {
        let image = UIGraphicsImageRenderer(size: CGSize(width: 1600, height: 1200)).image { context in
            for x in stride(from: 0, to: 1600, by: 8) {
                for y in stride(from: 0, to: 1200, by: 8) {
                    UIColor(hue: CGFloat((x * 7 + y * 13) % 360) / 360, saturation: 1, brightness: 1, alpha: 1).setFill()
                    context.fill(CGRect(x: x, y: y, width: 8, height: 8))
                }
            }
        }
        let big = try #require(image.jpegData(compressionQuality: 1))
        let limit = big.count / 3

        let smaller = try ScanPhotoSizing.fit(big, maxBytes: limit)

        #expect(smaller.count <= limit)
        #expect(UIImage(data: smaller) != nil)
        #expect(try ScanPhotoSizing.fit(big, maxBytes: big.count) == big)
        #expect(throws: ScanUploadError.package("A panel photo is larger than the server takes (30 MB) and could not be made smaller.")) {
            _ = try ScanPhotoSizing.fit(Data(repeating: 7, count: 100), maxBytes: 10)
        }
    }

    @Test func thePhotosAScanHoldsAreCounted() throws {
        let folder = try ScanUploadKit.package()
        #expect(ScanPhotoAdder.listedCount(in: folder) == 0)

        try ScanPhotoAdder.set([try photo([1], cell: nil)], in: folder)

        #expect(ScanPhotoAdder.listedCount(in: folder) == 1)
    }

    @Test func anUnfinishedRecordingTakesNoPhotos() throws {
        let folder = try ScanUploadKit.package(complete: false)

        #expect(throws: ScanUploadError.self) {
            try ScanPhotoAdder.set([try photo([1], cell: nil)], in: folder)
        }
    }

    @Test func aNewScanIdChangesOnlyTheId() throws {
        let folder = try ScanUploadKit.package()
        let before = try manifest(folder)

        let renewed = try ScanPackageIdentity.renew(folder)

        var after = try manifest(folder)
        #expect(renewed != before.scanId && after.scanId == renewed)
        after.scanId = before.scanId
        #expect(after == before)
    }

    @Test func aDraftGivesItsPlacedPhotosFirstThenTheOthers() {
        let store = PanelPhotoStore(folder: URL(filePath: "/tmp/panel"))
        var draft = PanelPhotoDraft(wallId: UUID())
        draft.answers = [
            PanelPhotoAnswer(cell: PanelCell(col: 1, row: 0), file: "b.jpg"), PanelPhotoAnswer(cell: PanelCell(col: -1, row: 0), file: "a.jpg"),
        ]
        draft.waiting = ["c.jpg"]

        let sources = ScanPhotoSource.from(draft, store: store)

        #expect(sources.map(\.url.lastPathComponent) == ["a.jpg", "b.jpg", "c.jpg"])
        #expect(sources.map(\.cell) == [PanelCell(col: -1, row: 0), PanelCell(col: 1, row: 0), nil])
    }
}

/// The repair at launch and a reader's change of photos never run into each other.
struct ScanPhotoAdderLockTests {
    @Test func aRepairDuringAChangeLeavesEveryListedPhoto() async throws {
        let folder = try ScanUploadKit.package()
        let photos = try (0..<20).map { index -> ScanPhotoSource in
            let url = FileManager.default.temporaryDirectory.appending(path: "big-\(UUID().uuidString).jpg")
            try Data(repeating: UInt8(index), count: 2_000_000).write(to: url)
            return ScanPhotoSource(url: url, cell: nil)
        }

        async let change: Int = Task.detached { try ScanPhotoAdder.set(photos, in: folder) }.value
        for _ in 0..<50 {
            ScanPhotoAdder.repair(folder)
            await Task.yield()
        }
        #expect(try await change == 20)

        let package = try ScanUploadPackage.read(folder)
        #expect(package.files.keys.filter { $0.hasPrefix("photos/") }.count == 20)
    }
}
