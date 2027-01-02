import Foundation
import Observation

/// The Offline storage card's state: what this iPhone saved for the active instance, read from disk, with Remove for one
/// wall and Clear for all. Unsent writes stay (they are not part of the cache).
@MainActor
@Observable
final class OfflineStorageModel {
    private(set) var report = OfflineStorageReport()
    private(set) var isLoaded = false
    private(set) var availableBytes: Int64?

    /// Below this, the card says the iPhone is nearly out of room.
    static let lowSpace: Int64 = 500_000_000

    var isLowOnSpace: Bool {
        availableBytes.map { $0 < Self.lowSpace } ?? false
    }

    func refresh(instance: URL?) async {
        if let sample = DebugLaunch.offlineSample {
            report = sample
            isLoaded = true
            return
        }
        guard let instance else {
            report = OfflineStorageReport()
            isLoaded = true
            return
        }
        let documents = WallCaches.documents(for: instance)
        let images = WallCaches.images(partition: WallCaches.partition(for: instance))
        let models = ProductModelStore(partition: WallCaches.partition(for: instance)).folder
        report = await Task.detached {
            OfflineStorageReader.read(documents: documents, images: images, models: models)
        }.value
        availableBytes = Self.available()
        isLoaded = true
    }

    /// Forgets every saved wall of the instance; the walls download again when they are next opened.
    func clear(instance: URL?) async {
        guard let instance else {
            return
        }
        WallCaches.clear(for: instance)
        await refresh(instance: instance)
    }

    /// Forgets one wall: its index, documents and the photos no other saved wall uses.
    func remove(_ wall: OfflineWallUsage, instance: URL?) async {
        guard let instance else {
            return
        }
        let documents = WallCaches.documents(for: instance)
        let images = WallCaches.images(partition: WallCaches.partition(for: instance))
        await Task.detached {
            for file in wall.ownFiles {
                let parts = file.split(separator: "/", maxSplits: 1).map(String.init)
                guard parts.count == 2 else {
                    continue
                }
                let folder = parts[0] == "photos" ? images.folder : documents.folder
                try? FileManager.default.removeItem(at: folder.appending(path: parts[1]))
            }
        }.value
        WallImageCache.shared.removeAll()
        await refresh(instance: instance)
    }

    private static func available() -> Int64? {
        let values = try? URL.documentsDirectory.resourceValues(forKeys: [.volumeAvailableCapacityForImportantUsageKey])
        return values?.volumeAvailableCapacityForImportantUsage
    }
}
