import UIKit

/// Hold product pictures, kept like the wall photos: in memory, over their bytes on disk (per instance), over the
/// instance. The key is the product and its `imageSha`, which changes with the picture, so an entry is valid for ever.
final class HoldProductImages: @unchecked Sendable {
    static let shared = HoldProductImages()

    // NSCache is thread-safe; it drops entries under memory pressure.
    private let memory = NSCache<NSString, UIImage>()

    init() {
        memory.countLimit = 200
    }

    func removeAll() {
        memory.removeAllObjects()
    }

    /// The picture's size fitted into `side` x `side` pixels, keeping its aspect (never larger than it is).
    static func thumbnailSize(for size: CGSize, side: CGFloat = 144) -> CGSize {
        guard size.width > 0, size.height > 0 else {
            return CGSize(width: side, height: side)
        }
        let scale = min(side / size.width, side / size.height, 1)
        return CGSize(width: max((size.width * scale).rounded(), 1), height: max((size.height * scale).rounded(), 1))
    }

    static func key(_ product: HoldsDocumentProduct) -> String? {
        guard let sha = product.shownImageSha, !sha.isEmpty, sha.allSatisfy({ $0.isLetter || $0.isNumber }) else {
            return nil
        }
        return "product-\(WallPaths.id(product.id))-\(sha)"
    }

    func cached(_ product: HoldsDocumentProduct, partition: String) -> UIImage? {
        Self.key(product).flatMap { memory.object(forKey: "\(partition)/\($0)" as NSString) }
    }

    /// The product's picture, decoded for display; nil without one or while it cannot be loaded.
    func image(_ product: HoldsDocumentProduct, wallId: UUID? = nil, source: any WallDataSource) async -> UIImage? {
        guard let key = Self.key(product) else {
            return nil
        }
        if let image = cached(product, partition: source.cacheIdentity) {
            return image
        }
        let disk = WallCaches.images(partition: source.cacheIdentity)
        var bytes = disk.data(for: key)
        if bytes == nil {
            bytes = try? await read(product, wallId: wallId, source: source)
            if let bytes {
                disk.save(bytes, for: key)
            }
        }
        guard let bytes, let full = UIImage(data: bytes),
              let image = await full.byPreparingThumbnail(ofSize: Self.thumbnailSize(for: full.size))
        else {
            return nil
        }
        memory.setObject(image, forKey: "\(source.cacheIdentity)/\(key)" as NSString)
        return image
    }

    /// The wall's own picture has its own address; the shared one is the product's.
    private func read(_ product: HoldsDocumentProduct, wallId: UUID?, source: any WallDataSource) async throws -> Data? {
        if let wallId, let own = product.wallImageSha, own != product.imageSha {
            return try await source.holdProductImage(product.id, wallId: wallId, version: own)
        }
        return try await source.holdProductImage(product.id)
    }
}
