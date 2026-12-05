import Foundation

/// Keeps the scan upload records across launches.
protocol ScanUploadStore: Sendable {
    func load() -> [ScanUploadRecord]
    func save(_ records: [ScanUploadRecord])
}

/// The records in one JSON file in Application Support, written atomically.
struct FileScanUploadStore: ScanUploadStore {
    var file = URL.applicationSupportDirectory.appending(path: "ScanUploads/uploads.json")

    func load() -> [ScanUploadRecord] {
        guard let data = try? Data(contentsOf: file) else {
            return []
        }
        return (try? JSONDecoder().decode([ScanUploadRecord].self, from: data)) ?? []
    }

    func save(_ records: [ScanUploadRecord]) {
        try? FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? JSONEncoder().encode(records).write(to: file, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
    }
}
