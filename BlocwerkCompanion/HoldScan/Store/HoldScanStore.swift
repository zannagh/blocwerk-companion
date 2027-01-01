import Foundation

/// The hold scans on this iPhone, one folder each under Documents/HoldScans. They stay until someone deletes them.
struct HoldScanStore: Sendable {
    /// Below this much free space no scan and no computation starts. Apple's computation asks for room by the number of
    /// pictures the iPhone could take, probably 3 to 4.5 GB, and refuses otherwise.
    static let smallestFreeSpace: Int64 = 5_000_000_000
    /// A scan that has begun goes on down to this. Its pictures are kept and can be computed later.
    static let smallestWhileTaking: Int64 = 1_000_000_000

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
            // The app ended between removing the second model and saving the record.
            if record.result?.keepsPart == true,
               !FileManager.default.fileExists(atPath: folder.wholeModel.path) {
                record.result?.changeShape()
                record.result?.other = nil
            }
            // Also finishes a deletion the app did not get to the end of.
            if record.picturesAway == .deleted {
                try? removePictures(of: folder)
            }
            return HoldScanItem(
                folder: folder, record: record, pictures: folder.pictureCount, bytes: Self.bytes(in: url),
                pictureBytes: Self.pictureBytes(of: folder))
        }
        .sorted { $0.record.createdAt > $1.record.createdAt }
    }

    func delete(_ item: HoldScanItem) throws {
        try FileManager.default.removeItem(at: item.folder.url)
    }

    private var line: URL { root.appending(path: "line.json") }

    func readLine() -> HoldScanLine {
        (try? JSONDecoder().decode(HoldScanLine.self, from: Data(contentsOf: line))) ?? HoldScanLine()
    }

    /// Losing it costs a tap, so a full disk is no reason to stop.
    func write(_ value: HoldScanLine) {
        try? JSONEncoder().encode(value).write(to: line, options: .atomic)
    }

    static func bytes(in folder: URL) -> Int64 {
        let files = FileManager.default.enumerator(at: folder, includingPropertiesForKeys: [.fileSizeKey])
        return (files?.allObjects as? [URL] ?? []).reduce(0) { total, file in
            total + Int64((try? file.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0)
        }
    }

    static func hasRoomForAPicture(free: Int64? = FreeSpace.available()) -> Bool {
        free.map { $0 >= smallestWhileTaking } ?? true
    }

    /// Why there is too little room, nil when there is enough.
    /// - Parameter what: what needs the room, as the start of the sentence.
    static func missingRoom(for what: String, free: Int64? = FreeSpace.available()) -> String? {
        guard let free, free < smallestFreeSpace else {
            return nil
        }
        // Rounded down: 4.99 GB must not read as the 5 GB that are needed.
        let shown = free / 100_000_000 * 100_000_000
        return "\(what) needs \(text(smallestFreeSpace)) of free space. This iPhone has \(text(shown)) free."
    }

    private static func text(_ bytes: Int64) -> String {
        bytes.formatted(.byteCount(style: .file))
    }
}
