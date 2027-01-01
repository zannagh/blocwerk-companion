import Foundation
import Testing
@testable import Blocwerk

/// The two shapes of a split hold: which one is shown and shared, and what stays of it in the record.
@MainActor
struct HoldScanShapeChoiceTests {
    private static let split = HoldScanResult(
        pictures: 34, size: [0.09, 0.06, 0.02], triangles: 1300, modelBytes: 10, cutHeight: 0.003, isFree: true,
        isSplit: true, other: HoldModelNumbers(size: [0.15, 0.06, 0.02], triangles: 2400, modelBytes: 20))

    @Test func theOtherShapeComesWithItsNumbersAndGoesAgain() {
        var result = Self.split

        result.changeShape()

        #expect(result.keepsPart == true && result.triangles == 2400 && result.size.x == 0.15)
        #expect(HoldCutText.warning(for: result)?.contains("put back") == true)
        #expect(HoldTimesText.numbers(of: result).contains { $0.title == "Part along a crease" && $0.value == "Put back" })
        #expect(HoldTimesText.numbers(of: result).contains { $0.title.hasPrefix("Free of") && $0.value == "No" })

        result.changeShape()

        #expect(result == Self.split)
    }

    @Test func theChoiceIsKeptAndWhatIsShownIsShared() async throws {
        let store = HoldScanStore(root: .temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory))
        defer { try? FileManager.default.removeItem(at: store.root) }
        let item = try store.create(way: .wallGuide, device: "iPhone", system: "26")
        var record = item.record
        (record.state, record.result) = (.computed, Self.split)
        try item.folder.write(record)
        try Data("cut".utf8).write(to: item.folder.model)
        try Data("whole".utf8).write(to: item.folder.wholeModel)
        let library = HoldScanLibrary(store: store)

        library.changeShape(of: item.id)

        let kept = try #require(store.items().first)
        #expect(kept.record.result?.keepsPart == true)
        let shared = try await HoldScanExport.file(.model, of: kept)
        #expect(try Data(contentsOf: shared) == Data("whole".utf8))
        library.delete(kept)
        #expect(!FileManager.default.fileExists(atPath: item.folder.wholeModel.path))
    }

    /// The app ended between removing the second model and saving the record.
    @Test func aPutBackShapeThatIsGoneIsNotClaimed() throws {
        let store = HoldScanStore(root: .temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory))
        defer { try? FileManager.default.removeItem(at: store.root) }
        let item = try store.create(way: .wallGuide, device: "iPhone", system: "26")
        var record = item.record
        var result = Self.split
        result.changeShape()
        (record.state, record.result) = (.computed, result)
        try item.folder.write(record)
        try Data("cut".utf8).write(to: item.folder.model)

        let read = try #require(store.items().first)

        #expect(read.shownModel == read.folder.model && !read.hasOtherShape)
        let shown = try #require(read.record.result)
        #expect(shown.keepsPart == nil && shown.triangles == Self.split.triangles && shown.size == Self.split.size)
        #expect(HoldCutText.warning(for: shown)?.contains("put back") != true)
        #expect(!HoldTimesText.numbers(of: shown).contains { $0.value == "Put back" })
    }

    @Test func aScanWithoutTheSecondModelOffersNoChange() throws {
        let store = HoldScanStore(root: .temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory))
        defer { try? FileManager.default.removeItem(at: store.root) }
        var item = try store.create(way: .wallGuide, device: "iPhone", system: "26")
        item.record.result = Self.split

        #expect(!item.hasOtherShape)
        #expect(item.shownModel == item.folder.model)
    }
}
