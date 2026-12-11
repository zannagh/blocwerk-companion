import Foundation

/// The last demo wall each instance named, kept only so the saved demo still opens while the instance cannot be
/// reached. A fresh answer always replaces it, and "no demo" removes it.
struct DemoWallMemory {
    var defaults: UserDefaults = .standard

    func load(for instance: URL) -> DemoWall? {
        defaults.data(forKey: Self.key(for: instance)).flatMap { try? JSONDecoder().decode(DemoWall.self, from: $0) }
    }

    func save(_ demo: DemoWall, for instance: URL) {
        if let data = try? JSONEncoder().encode(demo) {
            defaults.set(data, forKey: Self.key(for: instance))
        }
    }

    func remove(for instance: URL) {
        defaults.removeObject(forKey: Self.key(for: instance))
    }

    static func key(for instance: URL) -> String {
        "demoWall-\(WallCaches.demoPartition(for: instance))"
    }
}
