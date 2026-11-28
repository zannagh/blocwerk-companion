import SwiftUI

/// One admin service per source for the app's lifetime: the stub keeps its changes while you move between pages.
@MainActor
enum WallAdmins {
    private static var services: [String: any WallAdminService] = [:]

    static func service(for source: any WallDataSource, readerId: UUID?) -> any WallAdminService {
        if let known = services[source.cacheIdentity] {
            return known
        }
        let made: any WallAdminService = if let http = source as? HTTPWallDataSource {
            HTTPWallAdminService(client: http.client)
        } else {
            StubWallAdminService(source: source, readerId: readerId ?? UUID())
        }
        services[source.cacheIdentity] = made
        return made
    }
}

extension EnvironmentValues {
    /// The wall admin pages' service; nil before an instance is set.
    @Entry var wallAdmin: (any WallAdminService)?
}
