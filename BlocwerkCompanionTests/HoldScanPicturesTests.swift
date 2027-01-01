@testable import Blocwerk
import Foundation
import Testing

/// Deleting a finished scan's pictures and keeping its model.
@MainActor
struct HoldScanPicturesTests {
    private let support = HoldScanPicturesSupport()
    private var store: HoldScanStore { support.store }
    private let files = FileManager.default

    @Test func theModelAndItsNumbersStay() throws {
        defer { support.remove() }
        let scan = try support.scan()
        let library = library()
        #expect(library.canDeletePictures(of: scan.id))

        library.deletePictures(of: scan.id)

        let item = try #require(library.item(scan.id))
        #expect(item.record.picturesAway == .deleted)
        #expect(try item.folder.readRecord().picturesAway == .deleted)
        #expect(item.hasModel)
        #expect(item.hasOtherShape)
        #expect(item.record.result == scan.record.result)
        #expect(files.fileExists(atPath: item.folder.model.path))
        #expect(files.fileExists(atPath: item.folder.wholeModel.path))
        for gone in [item.folder.pictures, item.folder.checkpoint, item.folder.uncut] {
            #expect(!files.fileExists(atPath: gone.path))
        }
        #expect(item.pictureBytes == 0)
        #expect(item.bytes < scan.bytes - scan.pictureBytes + 1000)
        #expect(!library.canDeletePictures(of: scan.id))
        #expect(HoldScanStatus.text(for: item, in: library) == "Model ready")
        library.changeShape(of: scan.id)
        #expect(library.item(scan.id)?.record.result?.keepsPart == true)
        #expect(library.item(scan.id)?.record.picturesAway == .deleted)
    }

    @Test func aScanWithoutPicturesIsNeverComputed() async throws {
        defer { support.remove() }
        let scan = try support.scan()
        var runs = 0
        let library = HoldScanLibrary(store: store, freeSpace: { nil }) { _, _ in
            runs += 1
            return (HoldScanPicturesSupport.result, [])
        }
        library.deletePictures(of: scan.id)

        library.compute([scan.id])
        library.computeAll()
        try await Task.sleep(for: .milliseconds(200))
        store.write(HoldScanLine(waiting: [scan.id]))
        library.resume()
        try await Task.sleep(for: .milliseconds(200))

        #expect(!library.isComputing)
        #expect(runs == 0)
        #expect(library.item(scan.id)?.canCompute == false)
    }

    @Test func aScanWithoutAModelKeepsItsPictures() throws {
        defer { support.remove() }
        let scan = try support.scan(computed: false)
        let library = library()

        library.deletePictures(of: scan.id)

        #expect(!library.canDeletePictures(of: scan.id))
        #expect(library.item(scan.id)?.record.picturesAway == nil)
        #expect(library.item(scan.id)?.pictures == HoldReconstruction.fewestPictures)
    }

    @Test func aLostModelFileKeepsThePictures() throws {
        defer { support.remove() }
        let scan = try support.scan()
        try files.removeItem(at: scan.folder.model)
        let library = library()

        library.deletePictures(of: scan.id)

        #expect(library.item(scan.id)?.pictures == HoldReconstruction.fewestPictures)
        #expect(library.item(scan.id)?.record.picturesAway == nil)
    }

    @Test func nothingIsDeletedWhileTheScanIsComputedOrWaits() async throws {
        defer { support.remove() }
        let first = try support.scan()
        let second = try support.scan()
        let library = HoldScanLibrary(store: store, freeSpace: { nil }) { _, _ in
            try await Task.sleep(for: .seconds(60))
            return (HoldScanPicturesSupport.result, [])
        }
        library.compute([first.id, second.id])
        for _ in 0..<500 where library.progress?.id != first.id {
            try await Task.sleep(for: .milliseconds(10))
        }

        for id in [first.id, second.id] {
            #expect(!library.canDeletePictures(of: id))
            library.deletePictures(of: id)
            #expect(library.item(id)?.record.picturesAway == nil)
            #expect(library.item(id)?.pictures == HoldReconstruction.fewestPictures)
        }
        library.stop()
    }

    /// The record is written first, so an app that ended in the middle finishes at the next start.
    @Test func aDeletionTheAppDidNotFinishIsFinished() throws {
        defer { support.remove() }
        let scan = try support.scan()
        var record = scan.record
        record.picturesAway = .deleted
        try scan.folder.write(record)

        let item = try #require(store.items().first)

        #expect(!files.fileExists(atPath: item.folder.pictures.path))
        #expect(!files.fileExists(atPath: item.folder.uncut.path))
        #expect(!files.fileExists(atPath: item.folder.checkpoint.path))
        #expect(files.fileExists(atPath: item.folder.model.path))
        #expect(files.fileExists(atPath: item.folder.wholeModel.path))
        #expect(item.pictures == 0 && item.pictureBytes == 0 && !item.canCompute)
    }

    /// Passes before the feature too: it holds that nothing new is asked of a record.
    @Test func aRecordOfAnEarlierBuildStillOpens() throws {
        defer { support.remove() }
        let scan = try support.scan()
        #expect(!String(decoding: try Data(contentsOf: scan.folder.record), as: UTF8.self).contains("picturesAway"))
        #expect(scan.record.picturesAway == nil)
        #expect(scan.pictures == HoldReconstruction.fewestPictures)
    }

    private func library() -> HoldScanLibrary {
        HoldScanLibrary(store: store, freeSpace: { nil }) { _, _ in (HoldScanPicturesSupport.result, []) }
    }
}
