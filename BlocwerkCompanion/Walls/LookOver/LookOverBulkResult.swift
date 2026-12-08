import Foundation

/// A group action's answer: how many of the listed findings it settled, of how many asked.
struct LookOverBulkResult: Decodable, Equatable, Sendable {
    let settled: Int
    let asked: Int
}
