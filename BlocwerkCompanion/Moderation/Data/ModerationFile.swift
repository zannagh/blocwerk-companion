import Foundation

/// What the iPhone keeps of one account's moderation, so blocked people and reported items stay hidden offline and
/// after a restart: the block list as the instance last gave it, and the items the reader reported. Never backed up.
struct ModerationFile: Codable, Sendable, Equatable {
    var blocked: [BlockedPerson] = []
    /// Comments, clips, photos and boulders the reader reported, hidden from them on this iPhone.
    var reported: Set<UUID> = []

    static func url(scope: String) -> URL {
        let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return support.appending(path: "moderation/\(scope).json", directoryHint: .notDirectory)
    }

    /// The stored file; an unreadable or missing one reads as empty.
    static func load(from url: URL) -> ModerationFile {
        guard let data = try? Data(contentsOf: url) else {
            return ModerationFile()
        }
        return (try? JSONDecoder().decode(ModerationFile.self, from: data)) ?? ModerationFile()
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
}
