import Foundation
import Synchronization

/// The package directories a recorder may still write to. Recovery never touches them.
final class OpenPackages: Sendable {
    static let shared = OpenPackages()

    private let paths = Mutex<Set<String>>([])

    func open(_ directory: URL) {
        paths.withLock { _ = $0.insert(Self.key(directory)) }
    }

    func close(_ directory: URL) {
        paths.withLock { _ = $0.remove(Self.key(directory)) }
    }

    func contains(_ directory: URL) -> Bool {
        paths.withLock { $0.contains(Self.key(directory)) }
    }

    private static func key(_ directory: URL) -> String {
        var path = directory.standardizedFileURL.path
        while path.count > 1, path.hasSuffix("/") {
            path.removeLast()
        }
        return path
    }
}
