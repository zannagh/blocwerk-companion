import Foundation

/// What this iPhone has saved for one instance: the whole size, and per wall (most space first).
struct OfflineStorageReport: Equatable {
    var total: Int64 = 0
    var documentBytes: Int64 = 0
    var photoBytes: Int64 = 0
    /// The 3D shapes of holds.
    var modelBytes: Int64 = 0
    var walls: [OfflineWallUsage] = []

    var isEmpty: Bool {
        total == 0 && walls.isEmpty
    }
}
