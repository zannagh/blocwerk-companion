import Foundation

/// Keeps the scan upload records across launches.
protocol ScanUploadStore: Sendable {
    func load() -> [ScanUploadRecord]
    func save(_ records: [ScanUploadRecord])
}

/// The records in one JSON file in Application Support, written atomically: `{"version": 1, "records": [...]}`. Each
/// record is read on its own, so one this version cannot read is skipped, not the whole list.
struct FileScanUploadStore: ScanUploadStore {
    static let version = 1

    private struct Stored: Codable {
        var version: Int
        var records: [Lenient]
    }

    /// A record, or nil for one that cannot be read.
    private struct Lenient: Codable {
        var record: ScanUploadRecord?

        init(_ record: ScanUploadRecord) {
            self.record = record
        }

        init(from decoder: any Decoder) throws {
            record = try? ScanUploadRecord(from: decoder)
        }

        func encode(to encoder: any Encoder) throws {
            try record.encode(to: encoder)
        }
    }

    var file = URL.applicationSupportDirectory.appending(path: "ScanUploads/uploads.json")

    func load() -> [ScanUploadRecord] {
        guard let data = try? Data(contentsOf: file),
              let stored = try? JSONDecoder().decode(Stored.self, from: data), stored.version <= Self.version
        else {
            return []
        }
        return stored.records.compactMap(\.record)
    }

    func save(_ records: [ScanUploadRecord]) {
        try? FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        let stored = Stored(version: Self.version, records: records.map(Lenient.init))
        try? JSONEncoder().encode(stored).write(to: file, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
    }
}
