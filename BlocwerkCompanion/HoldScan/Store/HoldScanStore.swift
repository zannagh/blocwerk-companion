import Foundation

/// The hold scans on this iPhone, one folder each under Documents/HoldScans. They stay until someone deletes them.
struct HoldScanStore: Sendable {
    /// Below this much free space no picture is taken: computing the model needs room as well.
    static let smallestFreeSpace: Int64 = 1_000_000_000

    var root = URL.documentsDirectory.appending(path: "HoldScans", directoryHint: .isDirectory)

    /// Makes the folder of a new scan.
    func create(way: HoldScanWay, device: String, system: String) throws -> HoldScanItem {
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        var kept = root
        try kept.setResourceValues(values)

        let highest = items().compactMap { Int($0.record.name.dropFirst("Hold ".count)) }.max() ?? 0
        let id = UUID()
        let folder = HoldScanFolder(url: root.appending(path: id.uuidString, directoryHint: .isDirectory))
        try FileManager.default.createDirectory(at: folder.pictures, withIntermediateDirectories: true)
        let record = HoldScanRecord(
            id: id, name: "Hold \(highest + 1)", way: way, createdAt: .now, device: device, system: system)
        try folder.write(record)
        return HoldScanItem(folder: folder, record: record, pictures: 0)
    }

    /// Newest first. A capture the app did not get to finish counts as taken: its pictures are there.
    func items() -> [HoldScanItem] {
        let folders = (try? FileManager.default.contentsOfDirectory(at: root, includingPropertiesForKeys: nil)) ?? []
        return folders.compactMap { url in
            let folder = HoldScanFolder(url: url)
            guard var record = try? folder.readRecord() else {
                return nil
            }
            if record.state == .capturing {
                record.state = .captured
            }
            return HoldScanItem(folder: folder, record: record, pictures: folder.pictureCount)
        }
        .sorted { $0.record.createdAt > $1.record.createdAt }
    }

    func delete(_ item: HoldScanItem) throws {
        try FileManager.default.removeItem(at: item.folder.url)
    }

    static func hasRoom(free: Int64? = FreeSpace.available()) -> Bool {
        free.map { $0 >= smallestFreeSpace } ?? true
    }
}
