import Foundation

/// One boulder action service per source: HTTP for an instance, the stub over the fixtures (kept, so a proposal
/// survives moving between pages).
@MainActor
enum BoulderActionServices {
    private static var services: [String: any BoulderActionService] = [:]

    static func service(for source: any WallDataSource) -> any BoulderActionService {
        if let known = services[source.cacheIdentity] {
            return known
        }
        let made: any BoulderActionService = if let http = source as? HTTPWallDataSource {
            HTTPBoulderActionService(client: http.client)
        } else {
            StubBoulderActionService()
        }
        services[source.cacheIdentity] = made
        return made
    }
}
