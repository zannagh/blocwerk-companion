@testable import Blocwerk
import Foundation
import simd
import Testing

/// Closing an older model when a file is damaged, a write fails or the app ends in the middle.
@MainActor
struct HoldScanOlderFailureTests {
    private let store = HoldScanStore(root: .temporaryDirectory.appending(path: "HoldScanFail-\(UUID().uuidString)"))

    @Test func aDamagedModelKeepsItsNumbersAndIsNotTriedAgain() async throws {
        defer { try? FileManager.default.removeItem(at: store.root) }
        let item = try scan(other: true)
        try Data("damaged".utf8).write(to: item.folder.model)
        try Data("damaged".utf8).write(to: item.folder.wholeModel)
        let library = HoldScanLibrary(store: store)

        await library.closeOlderModel(of: item.id)

        let result = try #require(library.item(item.id)?.record.result)
        let before = try #require(item.record.result)
        #expect(result.closed == false && result.other?.closed == false)
        #expect(result.size == before.size && result.triangles == before.triangles)
        #expect(result.modelBytes == before.modelBytes)
        #expect(result.other?.triangles == before.other?.triangles && result.other?.size == before.other?.size)
    }

    /// The app may end right after the file was replaced.
    @Test func thatTheSentShapeIsOlderIsSavedBeforeTheFileIsReplaced() async throws {
        defer { try? FileManager.default.removeItem(at: store.root) }
        let item = try scan(other: false)
        let library = HoldScanLibrary(store: store)
        var saidBefore: Bool?
        library.replaceFile = { file, aside in
            saidBefore = try item.folder.readRecord().link?.isOfOlderShape
            _ = try FileManager.default.replaceItemAt(file, withItemAt: aside)
        }

        await library.closeOlderModel(of: item.id)

        #expect(saidBefore == true)
        #expect(try item.folder.readRecord().link?.isOfOlderShape == true)
    }

    @Test func aFileThatIsNotReplacedTakesThatBack() async throws {
        defer { try? FileManager.default.removeItem(at: store.root) }
        let item = try scan(other: false)
        let library = HoldScanLibrary(store: store)
        library.replaceFile = { _, _ in throw HoldScanError.emptyModel }

        await library.closeOlderModel(of: item.id)

        let record = try item.folder.readRecord()
        #expect(record.link?.isOfOlderShape == nil)
        #expect(record.result?.closed == nil)
        #expect(try HoldModelFile.read(item.folder.model).closing == nil)
        #expect(try leftovers(in: item) == [])
    }

    @Test func aFailedWriteLeavesNoFileBehind() async throws {
        defer { try? FileManager.default.removeItem(at: store.root) }
        let item = try scan(other: true)
        // The second shape cannot be written: a folder is in its place.
        let blocker = item.folder.wholeModel.appendingPathExtension("closed")
        try FileManager.default.createDirectory(at: blocker.appending(path: "x"), withIntermediateDirectories: true)

        await #expect(throws: (any Error).self) {
            try await HoldOlderModel(folder: item.folder, cutHeight: HoldCutter.heights[0]).close()
        }

        #expect(!FileManager.default.fileExists(atPath: item.folder.model.appendingPathExtension("closed").path))
    }

    @Test func manyModelsAreReadAgainOnceAtTheEnd() async throws {
        defer { try? FileManager.default.removeItem(at: store.root) }
        for _ in 0..<3 {
            _ = try scan(other: false)
        }
        let library = HoldScanLibrary(store: store)
        let before = library.timesRead

        library.closeOlderModels()
        await library.closingWork?.value

        #expect(library.timesRead == before + 1)
        #expect(library.items.allSatisfy { $0.record.result?.closed == true })
    }

    private func leftovers(in item: HoldScanItem) throws -> [String] {
        try FileManager.default.contentsOfDirectory(atPath: item.folder.url.path).filter { $0.hasSuffix("closed") }
    }

    /// A linked scan with an open model, and with `other` a second shape.
    private func scan(other: Bool) throws -> HoldScanItem {
        let mesh = try HoldScanClosingShapes.dome()
        let item = try store.create(way: .wallGuide, device: "iPhone17,1", system: "27.3")
        try HoldModelFile(mesh: mesh).write(to: item.folder.model)
        var record = item.record
        record.state = .computed
        record.result = HoldScanResult(
            pictures: 30, size: mesh.size, triangles: mesh.triangleCount, modelBytes: 7,
            cutHeight: HoldCutter.heights[0])
        if other {
            try HoldModelFile(mesh: mesh).write(to: item.folder.wholeModel)
            record.result?.other = HoldModelNumbers(size: [0.2, 0.1, 0.1], triangles: 9, modelBytes: 9)
        }
        record.link = HoldScanLink(
            instance: "a", host: "b", wallId: UUID(), wallName: "c", productId: UUID(), productName: "d")
        try item.folder.write(record)
        return try #require(store.items().first { $0.id == item.id })
    }
}
