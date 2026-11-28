import Foundation
@testable import Blocwerk

/// A wall source that fails every call with one error.
struct RefusingWallSource: WallDataSource {
    let error: any Error
    var cacheIdentity = "refusing"

    func wallSummaries() async throws -> [WallSummary] { throw error }
    func wall(_ id: UUID) async throws -> WallData { throw error }
    func image(wallId: UUID, sha: String, width: Int) async throws -> Data { throw error }
}
