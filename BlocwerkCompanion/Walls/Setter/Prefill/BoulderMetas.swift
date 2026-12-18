import Foundation

/// The last `boulder-meta` answer per wall, so the boulder page can use what the wall page read. Each page reads it
/// again when it loads (the feed's `boulder.changed` and video rows reload the wall); nil until a read succeeded.
@MainActor
enum BoulderMetas {
    private static var byWall: [String: [UUID: BoulderMeta]] = [:]

    static func cached(_ wallId: UUID, in source: any WallDataSource) -> [UUID: BoulderMeta]? {
        byWall["\(source.cacheIdentity)|\(wallId)"]
    }

    /// Reads it again; keeps the last answer when the read fails (offline, an older instance).
    static func refresh(_ wallId: UUID, in source: any WallDataSource) async -> [UUID: BoulderMeta]? {
        guard !(source is PublicWallDataSource) else {
            return nil
        }
        let key = "\(source.cacheIdentity)|\(wallId)"
        if let entries = try? await SetterReads.service(for: source).meta(wallId) {
            byWall[key] = Dictionary(entries.map { ($0.boulderId, $0) }, uniquingKeysWith: { first, _ in first })
        }
        return byWall[key]
    }
}
