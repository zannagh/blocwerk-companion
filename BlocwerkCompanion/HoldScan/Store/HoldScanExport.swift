import Foundation

/// Makes the one file for the share sheet: the model alone, or all of a scan with pictures, poses, depth and times.
enum HoldScanExport {
    enum Content: Sendable {
        /// The USDZ file.
        case model
        /// Everything, as a zip file.
        case everything
    }

    static func url(_ content: Content, of item: HoldScanItem) -> URL {
        let name = item.record.name.replacing(" ", with: "-")
        return .temporaryDirectory.appending(
            path: content == .model ? "\(name).usdz" : "\(name)-\(item.record.way.rawValue).zip")
    }

    @concurrent
    static func file(_ content: Content, of item: HoldScanItem) async throws -> URL {
        let target = url(content, of: item)
        if content == .model {
            try Data(contentsOf: item.folder.model).write(to: target, options: .atomic)
        } else {
            try archive(item, to: target)
        }
        return target
    }

    private static func archive(_ item: HoldScanItem, to target: URL) throws {
        let names = try entryNames(in: item.folder)
        try PackageArchiver.checkSpace(for: names.map { item.folder.url.appending(path: $0) })
        let bare = try recordWithoutLinks(item)
        defer { try? FileManager.default.removeItem(at: bare.url) }
        do {
            let writer = try StoredZipWriter(url: target)
            for name in names {
                let folder = name == HoldScanFolder.recordFile ? bare : item.folder
                try writer.add(file: folder.url.appending(path: name), as: name)
            }
            try writer.close()
        } catch {
            try? FileManager.default.removeItem(at: target)
            throw error
        }
    }

    /// `scan.json` as it is shared: without where the shape was sent, which names a wall and a server.
    private static func recordWithoutLinks(_ item: HoldScanItem) throws -> HoldScanFolder {
        let folder = HoldScanFolder(url: .temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory))
        try FileManager.default.createDirectory(at: folder.url, withIntermediateDirectories: true)
        var record = item.record
        (record.link, record.oldLinks) = (nil, nil)
        try folder.write(record)
        return folder
    }

    /// All files but Apple's saved progress, which only this iPhone can use.
    static func entryNames(in folder: HoldScanFolder) throws -> [String] {
        try PackageArchiver.entryNames(in: folder.url).filter { !$0.hasPrefix("checkpoint/") }
    }
}
