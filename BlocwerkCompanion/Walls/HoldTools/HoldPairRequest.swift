import Foundation

/// The body of a merge, its preview and a join of two virtual holds: `secondId` is merged into `firstId`, which stays.
struct HoldPairRequest: Encodable, Equatable, Sendable {
    let firstId: String
    let secondId: String

    init(first: UUID, second: UUID) {
        firstId = WallPaths.id(first)
        secondId = WallPaths.id(second)
    }
}
