import Foundation

/// Names a background task by the instance, wall, scan and file it sends (`<origin> <wallId> <scanId> <file>`), so a
/// task the system kept running while the app was away is found again after a relaunch instead of being sent twice,
/// and never taken for the same file of another instance or wall.
struct ScanTaskKey: Hashable, Sendable {
    /// `https://host[:port]` of the instance.
    var origin: String
    var wallId: UUID
    var scanId: UUID
    var name: String

    var text: String {
        "\(origin) \(wallId.uuidString.lowercased()) \(scanId.uuidString.lowercased()) \(name)"
    }

    init(origin: String, wallId: UUID, scanId: UUID, name: String) {
        self.origin = origin
        self.wallId = wallId
        self.scanId = scanId
        self.name = name
    }

    init?(_ text: String?) {
        let parts = text?.split(separator: " ", maxSplits: 3).map(String.init) ?? []
        guard parts.count == 4, let wallId = UUID(uuidString: parts[1]), let scanId = UUID(uuidString: parts[2]) else {
            return nil
        }
        self.init(origin: parts[0], wallId: wallId, scanId: scanId, name: parts[3])
    }

    /// The key of a file request (`…/walls/{wallId}/scans/{scanId}/files/{name}`).
    init?(request url: URL, name: String) {
        let parts = url.pathComponents
        guard let walls = parts.firstIndex(of: "walls"), parts.indices.contains(walls + 3), parts[walls + 2] == "scans",
              let wallId = UUID(uuidString: parts[walls + 1]), let scanId = UUID(uuidString: parts[walls + 3]),
              let origin = Self.origin(of: url)
        else {
            return nil
        }
        self.init(origin: origin, wallId: wallId, scanId: scanId, name: name)
    }

    static func origin(of url: URL) -> String? {
        guard let scheme = url.scheme?.lowercased(), let host = url.host()?.lowercased() else {
            return nil
        }
        return url.port.map { "\(scheme)://\(host):\($0)" } ?? "\(scheme)://\(host)"
    }
}
