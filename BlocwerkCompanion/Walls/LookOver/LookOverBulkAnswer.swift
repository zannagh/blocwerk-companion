import Foundation

/// The answer of a group action, with the look-over's state after it.
struct LookOverBulkAnswer: Decodable, Equatable, Sendable {
    let result: LookOverBulkResult
    let state: WallLookOver
}
