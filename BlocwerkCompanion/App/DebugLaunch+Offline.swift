import Foundation

extension DebugLaunch {
    /// `-bwOfflineSample YES` shows the Offline storage card with two saved walls, without a cache on disk.
    static var offlineSample: OfflineStorageReport? {
        #if DEBUG
        guard UserDefaults.standard.bool(forKey: "bwOfflineSample") else {
            return nil
        }
        let walls = [
            OfflineWallUsage(
                id: UUID(), name: "Home Wall", bytes: 38_400_000, documentCount: 9, photoCount: 14, isReady: true, ownFiles: []),
            OfflineWallUsage(
                id: UUID(), name: "Boulder Gym", bytes: 12_700_000, documentCount: 7, photoCount: 6, isReady: true, ownFiles: []),
        ]
        return OfflineStorageReport(total: 51_100_000, documentBytes: 800_000, photoBytes: 50_300_000, walls: walls)
        #else
        nil
        #endif
    }
}
