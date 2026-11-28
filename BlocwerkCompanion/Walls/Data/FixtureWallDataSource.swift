import Foundation

/// Reads documents captured from a local instance (the `bwfx-*` files, debug builds only). Each route maps to one
/// flat file name, so the bytes are exactly what the instance served.
struct FixtureWallDataSource: DocumentWallDataSource {
    var bundle: Bundle = .main

    var cacheIdentity: String {
        "fixtures"
    }

    func fetch(_ path: String) async throws -> Data? {
        guard let name = Self.fileName(for: path), let url = bundle.url(forResource: name, withExtension: nil) else {
            return nil
        }
        return try Data(contentsOf: url)
    }

    /// The fixture file of a route: `bwfx-cache-summary.json`, `bwfx-docs-{w}.json`, `bwfx-{kind}-{sha}.json`,
    /// `bwfx-mine-{w}.json` (captured from the cookie route `/api/me/walls/{w}/mine`, the same handler as the
    /// device key's `/api/v1/me/walls/{w}/mine`) or `bwfx-a-{sha}-{width}.jpg`.
    static func fileName(for path: String) -> String? {
        let parts = path.split(separator: "/").map(String.init)
        switch parts.count {
        case 3 where parts == ["api", "me", "cache-summary"]:
            return "bwfx-cache-summary.json"
        case 4 where parts[1] == "walls" && parts[3] == "docs":
            return "bwfx-docs-\(parts[2]).json"
        case 6 where parts[1] == "v1" && parts[5] == "mine":
            return "bwfx-mine-\(parts[4]).json"
        case 6 where parts[3] == "d":
            return "bwfx-\(parts[4])-\(parts[5]).json"
        case 6 where parts[3] == "a":
            return "bwfx-a-\(parts[4])-\(parts[5]).jpg"
        default:
            return nil
        }
    }
}
