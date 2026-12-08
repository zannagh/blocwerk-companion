import Foundation

/// What the background session needs to send the next chunk of a large file by itself when one ends, while the app is
/// suspended or was ended by the system: where the file lies and how it is cut. Kept next to its chunks as
/// `<file>.chain` while a run sends the file; a pause, a stop (sign-out, another instance, the scan deleted) or the
/// run's end takes it away, so nothing goes on unasked. A chain also names its instance, and the session goes on only
/// while that instance is the one runs last sent to (`ScanChunkInstance`), so a chain left behind never sends under
/// another key.
struct ScanChunkChain: Codable, Equatable, Sendable {
    /// The file's path, from the home folder when it lies there (the app's folder moves with an update).
    var source: String
    var bytes: Int64
    var chunkBytes: Int64
    /// `https://host[:port]` of the instance the file goes to.
    var origin: String

    init(file: ScanUploadFile, chunkBytes: Int64, origin: String) {
        let path = file.url.path(percentEncoded: false)
        let home = URL.homeDirectory.path(percentEncoded: false)
        let homeSlash = home.hasSuffix("/") ? home : home + "/"
        source = path.hasPrefix(homeSlash) ? String(path.dropFirst(homeSlash.count)) : path
        bytes = file.bytes
        self.chunkBytes = chunkBytes
        self.origin = origin
    }

    var sourceURL: URL {
        source.hasPrefix("/") ? URL(filePath: source) : URL.homeDirectory.appending(path: source)
    }

    static func url(of name: String, scanId: UUID, root: URL = ScanChunkFiles.root) -> URL {
        ScanChunkFiles.folder(scanId: scanId, root: root).appending(path: fileName(name))
    }

    static func fileName(_ name: String) -> String {
        "\(ScanChunkFiles.flat(name)).chain"
    }

    func save(_ name: String, scanId: UUID, root: URL = ScanChunkFiles.root) throws {
        try FileManager.default.createDirectory(at: ScanChunkFiles.folder(scanId: scanId, root: root), withIntermediateDirectories: true)
        try JSONEncoder().encode(self).write(to: Self.url(of: name, scanId: scanId, root: root), options: .atomic)
    }

    static func load(_ name: String, scanId: UUID, root: URL = ScanChunkFiles.root) -> ScanChunkChain? {
        (try? Data(contentsOf: url(of: name, scanId: scanId, root: root))).flatMap { try? JSONDecoder().decode(Self.self, from: $0) }
    }

    static func remove(_ name: String, scanId: UUID, root: URL = ScanChunkFiles.root) {
        try? FileManager.default.removeItem(at: url(of: name, scanId: scanId, root: root))
    }

    /// Every chain of the scan: a pause stops the session from going on by itself.
    static func removeAll(scanId: UUID, root: URL = ScanChunkFiles.root) {
        removeAll(in: ScanChunkFiles.folder(scanId: scanId, root: root)) { _ in true }
    }

    /// Every chain of an instance's scans, or of all: their tasks carry a key that is no longer signed in.
    static func removeAll(origin: String?, root: URL = ScanChunkFiles.root) {
        let folders = (try? FileManager.default.contentsOfDirectory(at: root, includingPropertiesForKeys: nil)) ?? []
        for folder in folders where UUID(uuidString: folder.lastPathComponent) != nil {
            removeAll(in: folder) { chain in origin == nil || chain?.origin == origin }
        }
    }

    private static func removeAll(in folder: URL, where matches: (ScanChunkChain?) -> Bool) {
        let names = (try? FileManager.default.contentsOfDirectory(atPath: folder.path(percentEncoded: false))) ?? []
        for name in names where name.hasSuffix(".chain") {
            let url = folder.appending(path: name)
            let chain = (try? Data(contentsOf: url)).flatMap { try? JSONDecoder().decode(Self.self, from: $0) }
            if matches(chain) {
                try? FileManager.default.removeItem(at: url)
            }
        }
    }
}
