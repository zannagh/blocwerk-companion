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

    /// The scan view this iPhone kept for the wall, to show while `document` asks the instance again; nil without one.
    static func savedDocument(_ wallId: UUID, source: (any WallDataSource)?) -> ScanViewDocument? {
        guard let source = source as? any DocumentWallDataSource, let data = source.savedCopy(path(wallId)) else {
            return nil
        }
        return try? DocumentDecoder.decode(ScanViewDocument.self, from: data)
    }

    /// The wall's scan view as the instance has it now (the kept one while it cannot be reached), or nil when it has
    /// none, may not be seen or cannot be read now (offline, nothing kept).
    static func document(_ wallId: UUID, source: (any WallDataSource)?) async -> ScanViewDocument? {
        guard let source = source as? any DocumentWallDataSource,
              let data = try? await source.revalidate(path(wallId))
        else {
            return nil
        }
        return try? DocumentDecoder.decode(ScanViewDocument.self, from: data)
    }

    /// `onMissing` hears of a file the instance no longer has (404): the scan view naming it is out of date.
    static func file(
        _ wallId: UUID, sha: String, source: (any WallDataSource)?, onMissing: (@Sendable () async -> Void)? = nil
    ) async -> Data? {
        guard WallPaths.isSha(sha), let source = source as? any DocumentWallDataSource else {
            return nil
        }
        do {
            let data = try await source.fetch(filePath(wallId, sha: sha))
            if data == nil {
                await onMissing?()
            }
            return data
        } catch {
            return nil
        }
    }
}
