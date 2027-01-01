@testable import Blocwerk
import Foundation
import Testing

/// How much memory a computation had and took, for judging a real iPhone by its scans.
@MainActor
struct HoldScanMemoryTests {
    private let store = HoldScanStore(
        root: .temporaryDirectory.appending(path: "HoldScanMemoryTests-\(UUID().uuidString)"))

    @Test func theMeterSeesMemoryThatIsGivenBackAgain() async {
        let meter = MemoryMeter()
        let before = AppMemory.used
        let size = 300_000_000
        let block = UnsafeMutableRawPointer.allocate(byteCount: size, alignment: 16)
        memset(block, 1, size)
        try? await Task.sleep(for: .milliseconds(1200))
        block.deallocate()

        let memory = await meter.finish()

        #expect(before > 0)
        #expect((memory.peak ?? 0) >= before + 250_000_000)
    }

    @Test(arguments: [true, false])
    func aComputationLeavesItsMemoryInTheScan(works: Bool) async throws {
        defer { try? FileManager.default.removeItem(at: store.root) }
        let item = try store.create(way: .wallGuide, device: "iPhone17,1", system: "27.3")
        for number in 1...HoldReconstruction.fewestPictures {
            try Data([1]).write(to: item.folder.pictures.appending(path: "\(number).heic"))
        }
        var whileComputing: HoldScanRecord?
        let library = HoldScanLibrary(store: store, freeSpace: { nil }) { item, _ in
            whileComputing = try item.folder.readRecord()
            guard works else {
                throw HoldScanError.notPlaced
            }
            return (HoldScanResult(pictures: 12, size: [0.1, 0.1, 0.1], triangles: 1, modelBytes: 1), [])
        }

        library.compute([item.id])
        for _ in 0..<500 where library.item(item.id)?.record.memory?.peak == nil {
            try await Task.sleep(for: .milliseconds(10))
        }

        // On disk before the computation, in case iOS ends the app during it.
        #expect(whileComputing?.memory != nil)
        #expect(whileComputing?.memory?.peak == nil)
        #expect(try item.folder.readRecord().memory?.peak ?? 0 > 0)
        #expect(try String(contentsOf: item.folder.times, encoding: .utf8).contains("Most memory used: "))
    }

    @Test func aScanOfAnEarlierBuildHasNoMemoryNumbers() throws {
        let saved = """
        {"version": 1, "id": "5B000000-0000-4000-8000-000000000001", "name": "Hold 1", "way": "wallGuide",
         "createdAt": "2027-01-01T14:00:00Z", "device": "iPhone17,1", "system": "27.3",
         "state": {"captured": {}}, "times": []}
        """
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601

        let record = try decoder.decode(HoldScanRecord.self, from: Data(saved.utf8))

        #expect(record.memory == nil)
        #expect(HoldTimesText.memory(of: record).isEmpty)
    }

    @Test func theNumbersAreWrittenInWords() {
        var record = HoldScanRecord(
            id: UUID(), name: "Hold 1", way: .wallGuide, createdAt: .now, device: "iPhone17,1", system: "27.3")
        record.memory = HoldScanMemory(allowed: 6_000_000_000)
        #expect(HoldTimesText.memory(of: record).map(\.title) == ["Memory iOS gives the app"])
        record.memory?.peak = 2_800_000_000
        #expect(HoldTimesText.memory(of: record).map(\.title) == ["Memory iOS gives the app", "Most memory used"])
    }
}
