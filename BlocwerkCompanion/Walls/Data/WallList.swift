import Foundation

/// The reader's walls, and when they were saved if this is what the iPhone kept while offline.
struct WallList: Hashable, Sendable {
    let walls: [WallSummary]
    /// Nil when read from the instance just now.
    var savedAt: Date?
}
