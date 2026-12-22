import Foundation

/// What the queue keeps on disk for one instance: the writes not sent yet, and the reader's own confirmed ratings
/// (no document carries them, so the iPhone remembers the ones it set). Readable after the first unlock, so a retry
/// can run in the background; never backed up.
struct MarkQueueFile: Codable, Sendable {
    var entries: [QueuedMark] = []
    var ratings: [UUID: Int] = [:]
    /// The refused changes not dismissed yet, newest first.
    var refusals: [QueuedRefusal] = []

    init(entries: [QueuedMark] = [], ratings: [UUID: Int] = [:], refusals: [QueuedRefusal] = []) {
        self.entries = entries
        self.ratings = ratings
        self.refusals = refusals
    }

    /// A file from before the refusal log has none; it still loads.
    init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        entries = try container.decode([QueuedMark].self, forKey: .entries)
        ratings = try container.decode([UUID: Int].self, forKey: .ratings)
        refusals = try container.decodeIfPresent([QueuedRefusal].self, forKey: .refusals) ?? []
    }

    static func url(partition: String) -> URL {
        let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return support.appending(path: "mark-queue/\(partition).json", directoryHint: .notDirectory)
    }

    /// Names the key of writes from builds that stored neither account nor key. True when there were any.
    mutating func nameOldWrites(_ keyTag: String) -> Bool {
        var found = false
        for index in entries.indices where entries[index].ownerId == nil && entries[index].ownerTag == nil {
            entries[index].ownerTag = keyTag
            found = true
        }
        return found
    }

    /// The stored queue. A file this build cannot read is moved aside (`*.unreadable-<time>.json`), never wiped.
    static func load(from url: URL) -> MarkQueueFile {
        guard let data = try? Data(contentsOf: url) else {
            return MarkQueueFile()
        }
        if let file = try? JSONDecoder().decode(MarkQueueFile.self, from: data) {
            return file
        }
        let stamp = Int(Date.now.timeIntervalSince1970)
        let aside = url.deletingPathExtension().appendingPathExtension("unreadable-\(stamp).json")
        try? FileManager.default.moveItem(at: url, to: aside)
        return MarkQueueFile()
    }

    func save(to url: URL) {
        var folder = url.deletingLastPathComponent()
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        try? folder.setResourceValues(values)
        try? JSONEncoder().encode(self)
            .write(to: url, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
    }

    /// How many writes wait in an instance's queue on disk.
    static func unsentCount(partition: String) -> Int {
        guard let data = try? Data(contentsOf: url(partition: partition)) else {
            return 0
        }
        return (try? JSONDecoder().decode(MarkQueueFile.self, from: data))?.entries.count ?? 0
    }
}
