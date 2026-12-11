import Foundation

/// The scan files (the `/a/{sha}` originals: zoom tiles, mesh pieces, the texture) and the scan view document, kept on
/// disk per instance beside the photos, so a panel's zoom loads from the iPhone on the next visit. A file is kept only
/// once its bytes hash to its sha. The scan view changes with a new scan or photo, so it is kept with its ETag, shown
/// at once and asked again every time. An answer the server marks `no-store` (a kiosk's or a visitor's) is used but
/// never kept. Past `scanCapBytes` the least recently used files go; a download begun before a sign-out is not kept.
extension HTTPWallDataSource {
    /// A scan file from disk, else from the instance (checked against its sha, then kept). Off the main actor: it reads
    /// and writes files.
    @concurrent
    func scanFile(_ path: String, sha: String) async throws -> Data? {
        if let kept = scanStore.data(for: sha) {
            scanStore.touch(sha)
            return kept
        }
        let generation = ScanFileGenerations.current(scanStore)
        guard let answer = try await self.answer(path) else {
            return nil
        }
        guard Self.sha256(answer.data) == sha else {
            throw WallDataError.integrity(path)
        }
        if !Self.isNoStore(answer.response) {
            keep(answer.data, as: sha, since: generation)
        }
        return answer.data
    }

    func savedCopy(_ path: String) -> Data? {
        Self.revalidatedKey(for: path).flatMap { scanStore.data(for: "\($0).json") }
    }

    func revalidate(_ path: String) async throws -> Data? {
        guard let key = Self.revalidatedKey(for: path) else {
            return try await fetch(path)
        }
        return try await revalidated(path, key: key)
    }

    /// The document from the instance, asked with the kept one's ETag: unchanged (304), the kept one; changed, the new
    /// one in its place; gone, nil and the kept one dropped. While the instance cannot be reached, the kept one. A kept
    /// one served is marked as used, so the cap does not drop it before the tiles it names.
    @concurrent
    private func revalidated(_ path: String, key: String) async throws -> Data? {
        let kept = scanStore.data(for: "\(key).json")
        let generation = ScanFileGenerations.current(scanStore)
        var headers: [String: String] = [:]
        if kept != nil, let tag = scanStore.data(for: "\(key).etag").flatMap({ String(data: $0, encoding: .utf8) }) {
            headers["If-None-Match"] = tag
        }
        let answer: (data: Data, response: HTTPURLResponse)?
        do {
            answer = try await self.answer(path, headers: headers)
        } catch WallDataError.http(304) {
            touchSaved(key)
            return kept
        } catch WallDataError.notFound(let refused) {
            forget(key)
            throw WallDataError.notFound(refused)
        } catch {
            guard let kept else {
                throw error
            }
            touchSaved(key)
            return kept
        }
        guard let answer else {
            forget(key)
            return nil
        }
        forget(key)
        if !Self.isNoStore(answer.response) {
            if let tag = answer.response.value(forHTTPHeaderField: "ETag") {
                keep(Data(tag.utf8), as: "\(key).etag", since: generation)
            }
            keep(answer.data, as: "\(key).json", since: generation)
        }
        return answer.data
    }

    /// The sha of a scan file's path (`/api/walls/{w}/a/{sha}`, an original without a width); nil for anything else.
    static func scanFileSha(of path: String) -> String? {
        let parts = path.split(separator: "/").map(String.init)
        guard parts.count == 5, parts[3] == "a", WallPaths.isSha(parts[4]) else {
            return nil
        }
        return parts[4]
    }

    /// The disk name of a route kept with its ETag: a wall's scan view (`/api/walls/{w}/scan-view`).
    static func revalidatedKey(for path: String) -> String? {
        let parts = path.split(separator: "/").map(String.init)
        guard parts.count == 4, parts[1] == "walls", parts[3] == "scan-view" else {
            return nil
        }
        return "scan-view-\(parts[2])"
    }

    static func isNoStore(_ response: HTTPURLResponse) -> Bool {
        response.value(forHTTPHeaderField: "Cache-Control")?.lowercased().contains("no-store") ?? false
    }

    /// Saves unless the folder was cleared since `generation`; past the cap the folder is trimmed.
    private func keep(_ data: Data, as key: String, since generation: Int) {
        guard ScanFileGenerations.current(scanStore) == generation else {
            return
        }
        scanStore.save(data, for: key)
        ScanFileBudget.saved(data.count, in: scanStore, capBytes: scanCapBytes, keeping: key)
    }

    private func touchSaved(_ key: String) {
        scanStore.touch("\(key).json")
        scanStore.touch("\(key).etag")
    }

    private func forget(_ key: String) {
        scanStore.remove("\(key).json")
        scanStore.remove("\(key).etag")
    }
}
