import Foundation

/// Measures the wall caches of one instance: the documents folder (the wall list, each wall's index and its documents
/// by sha) and the photos folder (renditions by sha and width). Reading only.
enum OfflineStorageReader {
    static func read(documents: ShaFileStore, images: ShaFileStore, models: URL? = nil) -> OfflineStorageReport {
        let documentSizes = sizes(in: documents.folder)
        let photoSizes = sizes(in: images.folder)
        let usages = wallIndexNames(in: documentSizes).compactMap { usage(of: $0, documents: documents, documentSizes: documentSizes, photoSizes: photoSizes) }
        let documentBytes = documentSizes.values.reduce(0, +)
        let photoBytes = photoSizes.values.reduce(0, +)
        let modelBytes = models.map { sizes(in: $0).values.reduce(0, +) } ?? 0
        return OfflineStorageReport(
            total: documentBytes + photoBytes + modelBytes, documentBytes: documentBytes, photoBytes: photoBytes,
            modelBytes: modelBytes,
            walls: ownership(of: usages).sorted { $0.bytes > $1.bytes })
    }

    /// Every file of a folder with its size.
    static func sizes(in folder: URL) -> [String: Int64] {
        let urls = (try? FileManager.default.contentsOfDirectory(
            at: folder, includingPropertiesForKeys: [.fileSizeKey], options: [.skipsHiddenFiles])) ?? []
        var sizes: [String: Int64] = [:]
        for url in urls {
            sizes[url.lastPathComponent] = Int64((try? url.resourceValues(forKeys: [.fileSizeKey]))?.fileSize ?? 0)
        }
        return sizes
    }

    private static func wallIndexNames(in sizes: [String: Int64]) -> [String] {
        sizes.keys.filter { $0.hasPrefix("index-") && $0.hasSuffix(".json") }
    }

    /// One wall from its index: its documents by sha, the wall document for its name and photos, and the files of both
    /// kinds that exist on disk. Files are prefixed `documents/` or `photos/` so the two folders never collide.
    private static func usage(
        of indexName: String, documents: ShaFileStore, documentSizes: [String: Int64], photoSizes: [String: Int64]
    ) -> OfflineWallUsage? {
        let idText = indexName.dropFirst("index-".count).dropLast(".json".count)
        guard let wallId = UUID(uuidString: String(idText)),
              let indexData = documents.data(for: indexName),
              let index = try? DocumentDecoder.decode(DataDocumentIndex.self, from: indexData)
        else {
            return nil
        }
        var files: Set<String> = ["documents/\(indexName)"]
        var bytes = documentSizes[indexName] ?? 0
        var documentCount = 1
        for entry in index.docs {
            let name = "\(entry.kind)-\(entry.sha).json"
            if let size = documentSizes[name] {
                files.insert("documents/\(name)")
                bytes += size
                documentCount += 1
            }
        }
        let mine = "mine-\(wallId.uuidString.lowercased()).json"
        if let size = documentSizes[mine] ?? documentSizes["mine-\(wallId.uuidString).json"] {
            bytes += size
            files.insert("documents/\(documentSizes[mine] != nil ? mine : "mine-\(wallId.uuidString).json")")
        }
        let wall = index.sha(of: .wall).flatMap { documents.data(for: "wall-\($0).json") }
            .flatMap { try? DocumentDecoder.decode(WallDocument.self, from: $0) }
        var photoCount = 0
        let shas = Set((wall?.panels.compactMap(\.sha) ?? []) + [wall?.photoSha].compactMap { $0 })
        for (name, size) in photoSizes where shas.contains(where: { name.hasPrefix("\($0)-") }) {
            files.insert("photos/\(name)")
            bytes += size
            photoCount += 1
        }
        return OfflineWallUsage(
            id: wallId, name: wall?.name ?? "Wall", bytes: bytes, documentCount: documentCount, photoCount: photoCount,
            isReady: wall != nil, ownFiles: files)
    }

    /// Narrows each wall's files to the ones no other wall uses (a photo two walls share is freed only by removing both),
    /// and its size to what removing it frees is left as the full size, as the web shows it.
    private static func ownership(of usages: [OfflineWallUsage]) -> [OfflineWallUsage] {
        var uses: [String: Int] = [:]
        for usage in usages {
            usage.ownFiles.forEach { uses[$0, default: 0] += 1 }
        }
        return usages.map { usage in
            var narrowed = usage
            narrowed.ownFiles = usage.ownFiles.filter { uses[$0] == 1 }
            return narrowed
        }
    }
}
