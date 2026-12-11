import Foundation

/// The services kept beside wall sources (admin, boulder actions, 3D), one per `serviceIdentity`. A share-token source
/// whose token or wall changed gets a new identity under the same cache identity: the services made for the old one
/// are dropped then, so no stale token is kept in memory or used again.
struct ServiceShelf<Service> {
    private(set) var services: [String: Service] = [:]

    /// The source's service, made the first time it is asked for.
    mutating func service(for source: any WallDataSource, make: () -> Service) -> Service {
        if let known = services[source.serviceIdentity] {
            return known
        }
        services = services.filter { !Self.isStale($0.key, for: source) }
        let made = make()
        services[source.serviceIdentity] = made
        return made
    }

    /// A key (or a key's prefix up to `|`) made for an earlier identity of the same source: same cache identity,
    /// another wall or token.
    static func isStale(_ key: String, for source: any WallDataSource) -> Bool {
        let current = source.serviceIdentity
        guard current != source.cacheIdentity, key.hasPrefix(source.cacheIdentity + "|") else {
            return false
        }
        return key != current && !key.hasPrefix(current + "|")
    }
}
