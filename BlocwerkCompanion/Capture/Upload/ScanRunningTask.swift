import Foundation

/// A background task as the scan sender sees it: which file it sends and whether it may use mobile data.
struct ScanRunningTask: Equatable, Sendable {
    var id: Int
    var key: ScanTaskKey
    var allowsExpensive: Bool
}
