import UIKit

/// Decoded wall photos in memory, over their bytes on disk, over the data source. Keys are sha and width, so an
/// entry is valid for ever.
final class WallImageCache: @unchecked Sendable {
    static let shared = WallImageCache()

    // NSCache is thread-safe; it drops entries under memory pressure.
    private let memory = NSCache<NSString, UIImage>()
    private let disk: ShaFileStore

    init(disk: ShaFileStore = .images) {
        self.disk = disk
        memory.totalCostLimit = 192 * 1024 * 1024
    }

    func cached(_ sha: String, width: Int) -> UIImage? {
        memory.object(forKey: Self.key(sha, width) as NSString)
    }

    /// The first rendition in `widths` that loads, decoded for display.
    func image(
        wallId: UUID, sha: String, widths: [Int], source: any WallDataSource
    ) async -> (image: UIImage, width: Int)? {
        for width in widths {
            if let image = cached(sha, width: width) {
                return (image, width)
            }
            if let image = await load(wallId: wallId, sha: sha, width: width, source: source) {
                return (image, width)
            }
        }
        return nil
    }

    private func load(wallId: UUID, sha: String, width: Int, source: any WallDataSource) async -> UIImage? {
        let key = Self.key(sha, width)
        var bytes = disk.data(for: key)
        if bytes == nil {
            bytes = try? await source.image(wallId: wallId, sha: sha, width: width)
            if let bytes {
                disk.save(bytes, for: key)
            }
        }
        guard let bytes, let image = await UIImage(data: bytes)?.byPreparingForDisplay() else {
            return nil
        }
        let cost = Int(image.size.width * image.size.height * image.scale * image.scale * 4)
        memory.setObject(image, forKey: key as NSString, cost: cost)
        return image
    }

    private static func key(_ sha: String, _ width: Int) -> String {
        "\(sha)-\(width)"
    }
}
