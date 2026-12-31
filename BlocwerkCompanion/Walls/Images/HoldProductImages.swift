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
        guard let read = await bytes(product, key: key, wallId: wallId, source: source),
              let full = UIImage(data: read.data),
              let image = await full.byPreparingThumbnail(ofSize: Self.thumbnailSize(for: full.size))
        else {
            return nil
        }
        memory.setObject(image, forKey: "\(source.cacheIdentity)/\(read.key)" as NSString)
        return image
    }

    /// The picture from disk or the instance, with the key it belongs under. The wall's own has its own address;
    /// where that gives nothing, the shared one stands in, kept as the shared one so that the wall's is asked again.
    private func bytes(
        _ product: HoldsDocumentProduct, key: String, wallId: UUID?, source: any WallDataSource
    ) async -> (data: Data, key: String)? {
        let disk = WallCaches.images(partition: source.cacheIdentity)
        if let data = disk.data(for: key) {
            return (data, key)
        }
        if let wallId, let own = product.wallImageSha, own != product.imageSha {
            if let data = try? await source.holdProductImage(product.id, wallId: wallId, version: own) {
                disk.save(data, for: key)
                return (data, key)
            }
            var shared = product
            shared.wallImageSha = nil
            guard let sharedKey = Self.key(shared) else {
                return nil
            }
            return await bytes(shared, key: sharedKey, wallId: nil, source: source)
        }
        guard let data = try? await source.holdProductImage(product.id) else {
            return nil
        }
        disk.save(data, for: key)
        return (data, key)
    }
}
