import Foundation

/// The scan view routes, hand-written until the generated client covers them. Both go through the data source, so
/// they are signed with the device key, an original's bytes are checked against its sha, and the fixtures answer
/// them in debug builds. The server answers 404 where the reader may not see the scan (a guest, a non-device key)
/// or the wall has none; the panel photo then stays as it is.
enum ScanViewAPI {
    static func path(_ wallId: UUID) -> String {
        "/api/walls/\(WallPaths.id(wallId))/scan-view"
    }

    /// A tile, the mesh texture or a mesh piece: the original bytes of a scan file.
    static func filePath(_ wallId: UUID, sha: String) -> String {
        "/api/walls/\(WallPaths.id(wallId))/a/\(sha)"
    }

    /// The wall's scan view, or nil when it has none, may not be seen or cannot be read now (offline).
    static func document(_ wallId: UUID, source: (any WallDataSource)?) async -> ScanViewDocument? {
        guard let source = source as? any DocumentWallDataSource,
              let data = try? await source.fetch(path(wallId))
        else {
            return nil
        }
        return try? DocumentDecoder.decode(ScanViewDocument.self, from: data)
    }

    static func file(_ wallId: UUID, sha: String, source: (any WallDataSource)?) async -> Data? {
        guard WallPaths.isSha(sha), let source = source as? any DocumentWallDataSource else {
            return nil
        }
        return try? await source.fetch(filePath(wallId, sha: sha))
    }
}
