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

    /// Marks the file under `key` as just used, for `trim`.
    func touch(_ key: String) {
        try? FileManager.default.setAttributes([.modificationDate: Date()], ofItemAtPath: url(for: key).path())
    }

    /// Removes the least recently used files until the folder holds at most `capBytes`, and returns the bytes left. The
    /// file under `keeping` (just written) and hidden files (an atomic write still in progress) are never removed.
    @discardableResult
    func trim(toBytes capBytes: Int, keeping: String) -> Int {
        let keys: Set<URLResourceKey> = [.contentModificationDateKey, .fileSizeKey]
        guard let urls = try? FileManager.default.contentsOfDirectory(
            at: folder, includingPropertiesForKeys: Array(keys), options: .skipsHiddenFiles)
        else {
            return 0
        }
        let files = urls.map { url in
            let values = try? url.resourceValues(forKeys: keys)
            return (url: url, used: values?.contentModificationDate ?? .distantPast, bytes: values?.fileSize ?? 0)
        }
        var total = files.reduce(0) { $0 + $1.bytes }
        for file in files.filter({ $0.url.lastPathComponent != keeping }).sorted(by: { $0.used < $1.used }) {
            guard total > capBytes else {
                break
            }
            try? FileManager.default.removeItem(at: file.url)
            total -= file.bytes
        }
        return total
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
