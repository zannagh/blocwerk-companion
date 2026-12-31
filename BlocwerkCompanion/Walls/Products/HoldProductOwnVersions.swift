import Foundation
import Observation

/// Asks once per wall and product, until the wall's answers are forgotten: when its documents are read again, and
/// after an own save of a hold's product.
@MainActor
@Observable
final class HoldProductOwnVersions {
    static let shared = HoldProductOwnVersions()

    /// Counted up per wall each time its answers are forgotten, so that a line on screen asks again.
    private(set) var ages: [UUID: Int] = [:]
    @ObservationIgnored private var asks: [UUID: [String: Task<Bool?, Never>]] = [:]

    /// `served` is what the instance says it serves: one without the route, or one that has not said, is not asked.
    func shows(_ productId: UUID, wallId: UUID, source: any WallDataSource, served: ServedContract?) async -> Bool {
        guard served?.showsWallProducts == true else {
            return false
        }
        let key = "\(source.cacheIdentity)|\(WallPaths.id(productId))"
        let task = asks[wallId]?[key] ?? Task { await source.showsOwnVersion(of: productId, wallId: wallId) }
        asks[wallId, default: [:]][key] = task
        let answer = await task.value
        if answer == nil {
            asks[wallId]?[key] = nil
        }
        return answer == true
    }

    func forget(_ wallId: UUID) {
        if asks.removeValue(forKey: wallId) != nil {
            ages[wallId, default: 0] += 1
        }
    }
}
