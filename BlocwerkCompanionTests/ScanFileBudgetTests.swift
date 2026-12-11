import Foundation
import Testing
@testable import Blocwerk

/// The count of bytes in a scan file folder: kept right across a trim, an overwrite and a sign-out.
struct ScanFileBudgetTests {
    private let store = ShaFileStore(folder: FileManager.default.temporaryDirectory.appending(path: UUID().uuidString))

    private func save(_ key: String, bytes: Int = 10, cap: Int = 100, duringListing: () -> Void = {}) {
        store.save(Data(count: bytes), for: key)
        ScanFileBudget.saved(bytes, in: store, capBytes: cap, keeping: key, duringListing: duringListing)
    }

    private func setUsed(_ key: String, secondsAgo: TimeInterval) throws {
        let path = store.folder.appending(path: key).path()
        try FileManager.default.setAttributes([.modificationDate: Date(timeIntervalSinceNow: -secondsAgo)], ofItemAtPath: path)
    }

    @Test func aSaveDuringTheListingStaysCounted() {
        save("a") {
            save("b", bytes: 5)
        }
        #expect(ScanFileBudget.total(of: store) == 15)
    }

    @Test func aSaveDuringATrimThatEvictsStaysCounted() throws {
        save("a", cap: 25)
        save("b", cap: 25)
        try setUsed("a", secondsAgo: 100)
        save("c", cap: 25) {
            save("d", bytes: 5, cap: 100)
        }
        #expect(store.data(for: "a") == nil)
        #expect(ScanFileBudget.total(of: store) == 25)
    }

    @Test func evictionTakesTheEvictedBytesOffTheCount() throws {
        save("a", cap: 25)
        save("b", cap: 25)
        try setUsed("a", secondsAgo: 100)
        try setUsed("b", secondsAgo: 50)
        save("c", cap: 25)
        #expect(store.data(for: "a") == nil)
        #expect(store.data(for: "b") != nil)
        #expect(ScanFileBudget.total(of: store) == 20)
    }

    /// A file saved twice is counted twice until the next trim finds the real size.
    @Test func anOverwriteCountsHighUntilTheNextTrim() {
        save("a", cap: 25)
        save("a", cap: 25)
        #expect(ScanFileBudget.total(of: store) == 20)
        save("b", cap: 25)
        #expect(ScanFileBudget.total(of: store) == 20)
        #expect(store.data(for: "a") != nil && store.data(for: "b") != nil)
        #expect(ScanFileBudget.listingCount(of: store) == 2)
    }

    @Test func signingOutResetsTheCount() {
        save("a")
        save("b")
        ScanFileGenerations.removeAll(store)
        #expect(ScanFileBudget.total(of: store) == 0)
        save("c", bytes: 7)
        #expect(ScanFileBudget.total(of: store) == 7)
        #expect(ScanFileBudget.listingCount(of: store) == 1)
    }
}
