@testable import Blocwerk
import Foundation
import Testing

/// Scans on disk: they stay side by side, survive an app that ended, and go out as one file.
struct HoldScanStoreTests {
    private let store = HoldScanStore(root: URL.temporaryDirectory.appending(path: "HoldScanStoreTests-\(UUID().uuidString)"))

    @Test func scansStaySideBySideUntilDeleted() throws {
        defer { try? FileManager.default.removeItem(at: store.root) }
        let first = try create(.looseObject)
        let second = try create(.wallGuide)
        #expect([first.record.name, second.record.name] == ["Hold 1", "Hold 2"])

        try store.delete(first)

        #expect(store.items().map(\.id) == [second.id])
        #expect(try create(.wallArea).record.name == "Hold 3")
    }

    @Test func picturesOfACaptureThatWasCutOffCount() throws {
        defer { try? FileManager.default.removeItem(at: store.root) }
        let item = try create(.wallGuide)
        for number in 1...12 {
            try item.folder.write(Self.picture(number), image: Data([1]), depth: Data([2]))
        }
        // The app ended between a picture and its details, and another left a half name behind.
        try Data([1]).write(to: item.folder.pictures.appending(path: "0013.heic"))

        let found = try #require(store.items().first)

        #expect(found.record.state == .captured)
        #expect(found.canCompute)
        #expect(found.folder.readPictures().map(\.number) == Array(1...12))
        #expect(found.folder.readPictures().first?.transform?.columns.3 == [12, 13, 14, 15])
    }

    @MainActor
    @Test func theLogKeepsBoxAndTimes() throws {
        defer { try? FileManager.default.removeItem(at: store.root) }
        let item = try create(.wallGuide)
        let box = HoldBox(plane: HoldPlane(point: [0, 1, 0], normal: [0, 0, 1]), around: [0, 1, 0.1], width: 0.3)
        let log = HoldCaptureLog(item: item)

        log.captureStarts(box: box)
        log.captureEnds()

        let record = try item.folder.readRecord()
        #expect(record.box == box)
        #expect(record.state == .captured)
        #expect(record.times.map(\.step) == [.mark, .capture])
        let text = try String(contentsOf: item.folder.times, encoding: .utf8)
        #expect(text.contains("Take the pictures: 0 s"))
    }

    @Test func theExportHasAllButTheSavedProgress() async throws {
        defer { try? FileManager.default.removeItem(at: store.root) }
        let item = try create(.wallGuide)
        try item.folder.write(Self.picture(1), image: Data([1, 2, 3]), depth: Data([4]))
        try Data([5]).write(to: item.folder.model)
        try FileManager.default.createDirectory(at: item.folder.checkpoint, withIntermediateDirectories: true)
        try Data([6]).write(to: item.folder.checkpoint.appending(path: "progress"))

        let file = try await HoldScanExport.file(.everything, of: item)
        defer { try? FileManager.default.removeItem(at: file) }

        #expect(file.lastPathComponent == "Hold-1-wallGuide.zip")
        let entries = StoredZip.read(try Data(contentsOf: file))
        #expect(entries.map(\.name).sorted() == [
            "hold.usdz", "pictures/0001.depth", "pictures/0001.heic", "pictures/0001.json", "scan.json", "times.txt",
        ])
        #expect(entries.first { $0.name == "pictures/0001.heic" }?.data == Data([1, 2, 3]))
    }

    @Test func theModelGoesOutAlone() async throws {
        defer { try? FileManager.default.removeItem(at: store.root) }
        let item = try create(.looseObject)
        try Data([5]).write(to: item.folder.model)

        let file = try await HoldScanExport.file(.model, of: item)
        defer { try? FileManager.default.removeItem(at: file) }

        #expect(file.lastPathComponent == "Hold-1.usdz")
        #expect(try Data(contentsOf: file) == Data([5]))
    }

    @Test func aNearlyFullDiskTakesNoPictures() {
        #expect(!HoldScanStore.hasRoomForAPicture(free: 900_000_000))
        #expect(HoldScanStore.hasRoomForAPicture(free: 2_000_000_000))
        #expect(HoldScanStore.hasRoomForAPicture(free: nil))
    }

    @Test func tooLittleRoomSaysHowMuchIsNeededAndFree() {
        func size(_ bytes: Int64) -> String { bytes.formatted(.byteCount(style: .file)) }
        #expect(HoldScanStore.missingRoom(for: "Computing a model", free: 1_260_000_000)
            == "Computing a model needs \(size(5_000_000_000)) of free space. "
            + "This iPhone has \(size(1_200_000_000)) free.")
        // Never "needs 5 GB, has 5 GB".
        #expect(HoldScanStore.missingRoom(for: "Computing a model", free: 4_999_999_999)?
            .contains(size(4_900_000_000)) == true)
        #expect(HoldScanStore.missingRoom(for: "Computing a model", free: 5_000_000_000) == nil)
        #expect(HoldScanStore.missingRoom(for: "Computing a model", free: nil) == nil)
    }

    @Test func aStepDoneAgainReplacesItsTime() {
        var times: [HoldStepTime] = []
        times.set(.model, seconds: 60)
        times.set(.mark, seconds: 5)
        times.set(.model, seconds: 90)
        #expect(times == [HoldStepTime(step: .mark, seconds: 5), HoldStepTime(step: .model, seconds: 90)])
        #expect(times.total == 95)
    }

    private func create(_ way: HoldScanWay) throws -> HoldScanItem {
        try store.create(way: way, device: "iPhone18,1", system: "26.1")
    }

    private static func picture(_ number: Int) -> HoldPicture {
        HoldPicture(
            number: number, takenAt: Date(timeIntervalSince1970: 0), pose: (0..<16).map(Float.init),
            focalLength: [1, 1], principalPoint: [1, 1], width: 2, height: 2, depthWidth: 1, depthHeight: 1)
    }
}
