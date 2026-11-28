import Foundation

/// A write the instance applied, and when.
struct AppliedMark: Hashable, Sendable {
    let mark: QueuedMark
    let at: Date
}
