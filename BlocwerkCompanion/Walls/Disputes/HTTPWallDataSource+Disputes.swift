import Foundation
import Synchronization

extension HTTPWallDataSource {
    /// The instance's walls that answered 404 (an instance without the route, or no member): not asked again until the
    /// app starts anew.
    private static let withoutDisputes = Mutex<Set<String>>([])

    /// The wall's disputed grades, the saved answer while offline. Empty on any error: the marks are an extra.
    func gradeDisputes(_ wallId: UUID) async -> [GradeDispute] {
        let path = WallPaths.gradeDisputes(wallId)
        let route = "\(cacheIdentity)|\(path)"
        guard !Self.withoutDisputes.withLock({ $0.contains(route) }) else {
            return []
        }
        do {
            guard let data = try await fetch(path) else {
                _ = Self.withoutDisputes.withLock { $0.insert(route) }
                Self.savedKey(for: path).map(store.remove)
                return []
            }
            return try DocumentDecoder.decode(GradeDisputes.self, from: data).disputes
        } catch {
            return []
        }
    }
}
