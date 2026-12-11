import Foundation

/// Files named by their content hash in the app's caches. What is stored never changes, so it is never
/// revalidated; the system may purge the folder when space runs low.
struct ShaFileStore: Sendable {
    let folder: URL

    init(folder: URL) {
        self.folder = folder
    }

    init(name: String) {
        let caches = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
        self.init(folder: caches.appending(path: name, directoryHint: .isDirectory))
    }

    func data(for key: String) -> Data? {
        try? Data(contentsOf: url(for: key))
    }

    func save(_ data: Data, for key: String) {
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try? data.write(to: url(for: key), options: .atomic)
    }

    /// When the file under `key` was written.
    func savedAt(for key: String) -> Date? {
        (try? FileManager.default.attributesOfItem(atPath: url(for: key).path()))?[.modificationDate] as? Date
    }

    /// How many files have names starting with `prefix`.
    func count(prefix: String) -> Int {
        let names = (try? FileManager.default.contentsOfDirectory(atPath: folder.path())) ?? []
        return names.count { $0.hasPrefix(prefix) }
    }

    func remove(_ key: String) {
        try? FileManager.default.removeItem(at: url(for: key))
    }

    func removeAll() {
        try? FileManager.default.removeItem(at: folder)
    }

    private func url(for key: String) -> URL {
        folder.appending(path: key, directoryHint: .notDirectory)
    }
}
