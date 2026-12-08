import Foundation

/// Clears what an app kill left in `ScanChunks/`: chunk files cut out for a request that never got its answer here,
/// and chains of files no task sends any more. A file a task the system still sends uses stays (the task reads it, and
/// its end may start the next chunk); a scan that is not uploading any more loses its whole folder.
enum ScanChunkSweep {
    static func sweep(root: URL, uploading: Set<UUID>, running: [ScanTaskKey]) {
        let manager = FileManager.default
        let folders = (try? manager.contentsOfDirectory(at: root, includingPropertiesForKeys: nil)) ?? []
        for folder in folders where folder.lastPathComponent != ScanChunkInstance.url(root: root).lastPathComponent {
            guard let scanId = UUID(uuidString: folder.lastPathComponent), uploading.contains(scanId) else {
                try? manager.removeItem(at: folder)
                continue
            }
            let keep = kept(running.filter { $0.scanId == scanId }.map(\.name))
            let files = (try? manager.contentsOfDirectory(atPath: folder.path(percentEncoded: false))) ?? []
            for name in files where !keep.contains(name) {
                try? manager.removeItem(at: folder.appending(path: name))
            }
        }
    }

    /// The files the tasks named `names` (`file@start`, `pack@id`, or a whole `file`) still need.
    static func kept(_ names: [String]) -> Set<String> {
        var keep: Set<String> = []
        for name in names {
            if name.hasPrefix("pack@") {
                keep.insert(ScanPackFiles.fileName(id: String(name.dropFirst(5))))
                continue
            }
            guard let (file, start) = ScanChunkChainer.split(name) else {
                continue
            }
            keep.insert(ScanChunkFiles.chunkName(file, start: start))
            keep.insert(ScanChunkChain.fileName(file))
        }
        return keep
    }
}
