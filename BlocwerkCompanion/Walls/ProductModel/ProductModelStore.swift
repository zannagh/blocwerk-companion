import Foundation

/// The shapes this iPhone keeps, in Caches by their SHA-256, one folder per instance. All folders together hold at most
/// `capBytes`; past it the longest unused go first. Signing out removes the instance's folder.
struct ProductModelStore: Sendable {
    static let cap = 100 * 1024 * 1024

    private let root: URL
    private let files: ShaFileStore
    let capBytes: Int

    init(partition: String, root: URL? = nil, capBytes: Int = ProductModelStore.cap) {
        let caches = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
        self.root = (root ?? caches).appending(path: "hold-models", directoryHint: .isDirectory)
        files = ShaFileStore(folder: self.root.appending(path: partition, directoryHint: .isDirectory))
        self.capBytes = capBytes
    }

    /// This instance's files.
    var folder: URL {
        files.folder
    }

    /// Counts the removals, so that a download begun before a sign-out is not kept after it.
    var generation: Int {
        ScanFileGenerations.current(files)
    }

    /// The kept file, if it still hashes to its name.
    func data(for sha256: String) -> Data? {
        guard WallPaths.isSha(sha256), let data = files.data(for: sha256) else {
            return nil
        }
        guard HTTPWallDataSource.sha256(data) == sha256 else {
            files.remove(sha256)
            return nil
        }
        files.touch(sha256)
        return data
    }

    func save(_ data: Data, for sha256: String, since began: Int) {
        guard WallPaths.isSha(sha256), began == generation else {
            return
        }
        files.save(data, for: sha256)
        // Removed while it was written.
        guard began == generation else {
            files.remove(sha256)
            return
        }
        trim(keeping: sha256)
    }

    func removeAll() {
        ScanFileGenerations.removeAll(files)
    }

    private func trim(keeping: String) {
        let keys: Set<URLResourceKey> = [.contentModificationDateKey, .fileSizeKey, .isRegularFileKey]
        let found = FileManager.default.enumerator(
            at: root, includingPropertiesForKeys: Array(keys), options: .skipsHiddenFiles)
        let all = (found?.allObjects as? [URL] ?? []).compactMap { url -> (url: URL, used: Date, bytes: Int)? in
            guard let values = try? url.resourceValues(forKeys: keys), values.isRegularFile == true else {
                return nil
            }
            return (url, values.contentModificationDate ?? .distantPast, values.fileSize ?? 0)
        }
        var total = all.reduce(0) { $0 + $1.bytes }
        for file in all.filter({ $0.url.lastPathComponent != keeping }).sorted(by: { $0.used < $1.used }) {
            guard total > capBytes else {
                break
            }
            try? FileManager.default.removeItem(at: file.url)
            total -= file.bytes
        }
    }
}
