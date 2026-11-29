import Foundation

/// The variant links for a source: HTTP for an instance, the stub over the fixtures.
enum VariantServices {
    static func service(for source: any WallDataSource) -> any VariantService {
        if let http = source as? HTTPWallDataSource {
            return HTTPVariantService(client: http.client)
        }
        return StubVariantService()
    }
}
