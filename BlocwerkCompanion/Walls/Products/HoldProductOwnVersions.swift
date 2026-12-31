import Foundation

/// Asks each instance once per wall and product, and no more at all after it answered 404.
@MainActor
final class HoldProductOwnVersions {
    static let shared = HoldProductOwnVersions()

    private var asks: [String: Task<OwnVersion, Never>] = [:]
    private var without: Set<String> = []

    func shows(_ productId: UUID, wallId: UUID, source: any WallDataSource) async -> Bool {
        let server = source.cacheIdentity
        guard !without.contains(server) else {
            return false
        }
        let key = "\(server)|\(WallPaths.id(wallId))|\(WallPaths.id(productId))"
        let task = asks[key] ?? Task { await source.ownVersion(of: productId, wallId: wallId) }
        asks[key] = task
        let answer = await task.value
        if answer == .unknown {
            asks[key] = nil
        } else if answer == .noRoute {
            without.insert(server)
        }
        return answer == .yes
    }
}
