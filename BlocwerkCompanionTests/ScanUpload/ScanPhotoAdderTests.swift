import CryptoKit
import Foundation
import Testing
@testable import Blocwerk

/// Panel photos put into a saved scan before its upload: copied to `photos/`, listed with size and hash, each with
/// its panel or none, replaced when chosen again, and read back by the upload.
struct ScanPhotoAdderTests {
    private func photo(_ bytes: [UInt8], cell: PanelCell?) throws -> ScanPhotoSource {
        let url = FileManager.default.temporaryDirectory.appending(path: "panel-\(UUID().uuidString).jpg")
        try Data(bytes).write(to: url)
        return ScanPhotoSource(url: url, cell: cell)
    }

    private func manifest(_ folder: URL) throws -> CaptureManifest {
        try CaptureManifest.decoder().decode(CaptureManifest.self, from: Data(contentsOf: folder.appending(path: "manifest.json")))
    }

    @Test func photosAreCopiedListedAndPlaced() throws {
        let folder = try ScanUploadKit.package()
        let placed = try photo([0xFF, 0xD8, 1, 2, 3], cell: PanelCell(col: 1, row: -2))
        let open = try photo([0xFF, 0xD8, 9], cell: nil)

        let count = try ScanPhotoAdder.set([placed, open], in: folder)

        let read = try manifest(folder)
        #expect(count == 2)
        #expect(read.panelPhotos == [
            ManifestPanelPhoto(file: "photos/p01.jpg", col: 1, row: -2), ManifestPanelPhoto(file: "photos/p02.jpg", col: nil, row: nil),
        ])
        let entry = try #require(read.files.first { $0.name == "photos/p01.jpg" })
        let sha = SHA256.hash(data: Data([0xFF, 0xD8, 1, 2, 3])).map { String(format: "%02x", $0) }.joined()
        #expect(entry.bytes == 5 && entry.sha256 == sha)
        #expect(try Data(contentsOf: folder.appending(path: "photos/p02.jpg")) == Data([0xFF, 0xD8, 9]))
        let package = try ScanUploadPackage.read(folder)
        #expect(package.files["photos/p01.jpg"]?.bytes == 5)
    }

    @Test func aPhotoWithoutAPanelLeavesColAndRowOutOfTheJSON() throws {
        let folder = try ScanUploadKit.package()

        try ScanPhotoAdder.set([try photo([1], cell: nil)], in: folder)

        let text = try String(contentsOf: folder.appending(path: "manifest.json"), encoding: .utf8)
        #expect(text.contains(#""panelPhotos":[{"file":"photos/p01.jpg"}]"#))
    }

    @Test func choosingAgainReplacesThePhotosAndNoneTakesThemOut() throws {
        let folder = try ScanUploadKit.package()
        let before = try manifest(folder).files.count
        try ScanPhotoAdder.set([try photo([1], cell: nil), try photo([2], cell: nil)], in: folder)

        try ScanPhotoAdder.set([try photo([3], cell: PanelCell(col: 0, row: 0))], in: folder)
        #expect(try manifest(folder).files.filter { $0.name.hasPrefix("photos/") }.map(\.name) == ["photos/p01.jpg"])

        try ScanPhotoAdder.set([], in: folder)
        let read = try manifest(folder)
        #expect(read.files.count == before)
        #expect(read.panelPhotos == nil)
        #expect(!FileManager.default.fileExists(atPath: folder.appending(path: "photos").path(percentEncoded: false)))
    }

    @Test func atMostTwentyPhotosAndOnePerPanel() throws {
        let folder = try ScanUploadKit.package()
        let cell = PanelCell(col: 2, row: 0)
        let photos = try (0..<22).map { try photo([UInt8($0)], cell: $0 < 2 ? cell : nil) }

        let count = try ScanPhotoAdder.set(photos, in: folder)

        let entries = try #require(try manifest(folder).panelPhotos)
        #expect(count == 20)
        #expect(try manifest(folder).files.filter { $0.name.hasPrefix("photos/") }.count == 20)
        #expect(entries[0].col == 2 && entries[1].col == nil)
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
        #expect(try Data(contentsOf: folder.appending(path: "photos/p01.jpg")) == Data([1]))
        #expect(!FileManager.default.fileExists(atPath: folder.appending(path: "photos.new").path(percentEncoded: false)))
        #expect(try ScanUploadPackage.read(folder).files["photos/p01.jpg"] != nil)
    }

    @Test func aRewriteIsNeededForNewPhotosOrPhotosStillListed() throws {
        let folder = try ScanUploadKit.package()
        #expect(!ScanPhotoAdder.needsSet([], in: folder))
        #expect(ScanPhotoAdder.needsSet([try photo([1], cell: nil)], in: folder))

        try ScanPhotoAdder.set([try photo([1], cell: nil)], in: folder)
        try FileManager.default.removeItem(at: folder.appending(path: "photos"))

        #expect(ScanPhotoAdder.needsSet([], in: folder))
    }

    @Test func anUnfinishedRecordingTakesNoPhotos() throws {
        let folder = try ScanUploadKit.package(complete: false)

        #expect(throws: ScanUploadError.self) {
            try ScanPhotoAdder.set([try photo([1], cell: nil)], in: folder)
        }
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
