import Foundation
import Testing
@testable import Blocwerk

/// The upload records on disk: versioned, and one record that cannot be read does not take the others with it.
struct FileScanUploadStoreTests {
    private let store = FileScanUploadStore(file: FileManager.default.temporaryDirectory.appending(path: "uploads-\(UUID().uuidString).json"))

    private func record(_ status: ScanUploadStatus = .uploading) -> ScanUploadRecord {
        ScanUploadRecord(
            scanId: UUID(), folderName: "scan", wallId: UUID(), wallName: "The Attic", instance: "i", instanceHost: "x.test",
            allowsCellular: false, startedAt: Date(timeIntervalSince1970: 1_800_000_000), status: status)
    }

    @Test func recordsComeBackAsSaved() {
        let records = [record(), record(.stopped(message: "Paused.")), record(.received(at: Date(timeIntervalSince1970: 1_800_000_100)))]

        store.save(records)

        #expect(store.load() == records)
    }

    @Test func aRecordThatCannotBeReadIsSkippedTheOthersStay() throws {
        let good = record()
        store.save([good])
        var json = try #require(try JSONSerialization.jsonObject(with: Data(contentsOf: store.file)) as? [String: Any])
        var list = try #require(json["records"] as? [Any])
        list.append(["scanId": "not a uuid"])
        json["records"] = list
        try JSONSerialization.data(withJSONObject: json).write(to: store.file)

        #expect(store.load() == [good])
    }

    @Test func aNewerVersionIsNotRead() throws {
        try Data(#"{"version": 99, "records": []}"#.utf8).write(to: store.file)

        #expect(store.load().isEmpty)
        #expect(FileScanUploadStore.version == 1)
    }
}
