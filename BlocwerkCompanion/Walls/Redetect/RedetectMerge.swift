import Foundation

/// A pair of stored holds a re-detect merged.
struct RedetectMerge: Decodable, Equatable, Sendable {
    let keptId: UUID
    let removedId: UUID
}
