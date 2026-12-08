import Foundation

/// The instance whose chunks the background session may go on with by itself: `ScanChunks/instance`, set by a run as it
/// starts a chunked file and cleared by a stop of that instance or of all. A chain of another instance is not followed,
/// so after a switch of instance (or a sign-out) a chunk that ends never starts the next one with the old key.
enum ScanChunkInstance {
    static func url(root: URL = ScanChunkFiles.root) -> URL {
        root.appending(path: "instance")
    }

    static func current(root: URL = ScanChunkFiles.root) -> String? {
        (try? String(contentsOf: url(root: root), encoding: .utf8)).flatMap { $0.isEmpty ? nil : $0 }
    }

    static func set(_ origin: String, root: URL = ScanChunkFiles.root) {
        guard current(root: root) != origin else {
            return
        }
        try? FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        try? Data(origin.utf8).write(to: url(root: root), options: .atomic)
    }

    /// Clears the instance when it is `origin`, or whatever it is when `origin` is nil.
    static func clear(_ origin: String?, root: URL = ScanChunkFiles.root) {
        if origin == nil || current(root: root) == origin {
            try? FileManager.default.removeItem(at: url(root: root))
        }
    }
}
