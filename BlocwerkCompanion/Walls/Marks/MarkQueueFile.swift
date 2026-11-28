import Foundation

/// What the queue keeps on disk for one instance: the writes not sent yet, and the reader's own ratings (no
/// document carries them, so the iPhone remembers the ones it set).
struct MarkQueueFile: Codable, Sendable {
    var entries: [QueuedMark] = []
    var ratings: [UUID: Int] = [:]

    static func url(partition: String) -> URL {
        let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return support.appending(path: "mark-queue/\(partition).json", directoryHint: .notDirectory)
    }

    static func load(from url: URL) -> MarkQueueFile {
        guard let data = try? Data(contentsOf: url) else {
            return MarkQueueFile()
        }
        return (try? JSONDecoder().decode(MarkQueueFile.self, from: data)) ?? MarkQueueFile()
    }

    func save(to url: URL) {
        try? FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? JSONEncoder().encode(self).write(to: url, options: .atomic)
    }
}
