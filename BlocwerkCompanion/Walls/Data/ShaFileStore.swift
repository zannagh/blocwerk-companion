import Foundation

/// Files named by their content hash in the app's caches. What is stored never changes, so it is never
/// revalidated; the system may purge the folder when space runs low.
struct ShaFileStore: Sendable {
    let folder: URL

    static let documents = ShaFileStore(name: "wall-documents")
    static let images = ShaFileStore(name: "wall-images")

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

    private func url(for key: String) -> URL {
        folder.appending(path: key, directoryHint: .notDirectory)
    }
}
