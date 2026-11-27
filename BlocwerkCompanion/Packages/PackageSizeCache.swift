import Foundation
import Synchronization

/// Sizes of completed packages, so each is added up once.
final class PackageSizeCache: Sendable {
    static let shared = PackageSizeCache()

    private let sizes = Mutex<[String: Int64]>([:])

    func size(of package: URL, compute: () -> Int64) -> Int64 {
        if let known = sizes.withLock({ $0[package.path] }) {
            return known
        }
        let size = compute()
        sizes.withLock { $0[package.path] = size }
        return size
    }

    func remove(_ package: URL) {
        sizes.withLock { $0[package.path] = nil }
    }
}
