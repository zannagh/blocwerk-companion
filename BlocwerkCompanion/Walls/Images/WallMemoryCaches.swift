import Foundation

/// The decoded pictures kept in memory for every source: the app's shared ones, or a test's own.
struct WallMemoryCaches: Sendable {
    var images: WallImageCache
    var products: HoldProductImages

    static var shared: WallMemoryCaches {
        WallMemoryCaches(images: .shared, products: .shared)
    }

    func removeAll() {
        images.removeAll()
        products.removeAll()
    }
}
