import SwiftUI

/// One 3D service per source, and what each wall answered, so swiping the carousel does not ask again.
@MainActor
enum View3DServices {
    private static var services: [String: any View3DService] = [:]
    private static var statuses: [String: View3DStatus] = [:]

    static func service(for source: any WallDataSource) -> any View3DService {
        if let known = services[source.cacheIdentity] {
            return known
        }
        let made: any View3DService = if let http = source as? HTTPWallDataSource {
            HTTPView3DService(client: http.client)
        } else {
            StubView3DService()
        }
        services[source.cacheIdentity] = made
        return made
    }

    /// The wall's status, asked once per app run; nil when it could not be asked (offline, an older instance).
    static func status(of wallId: UUID, in source: any WallDataSource) async -> View3DStatus? {
        let key = "\(source.cacheIdentity)|\(wallId)"
        if let known = statuses[key] {
            return known
        }
        guard let status = try? await service(for: source).status(wallId) else {
            return nil
        }
        statuses[key] = status
        return status
    }
}
