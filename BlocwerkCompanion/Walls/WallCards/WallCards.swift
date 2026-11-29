import Foundation

/// The wall card reads for a source: HTTP for an instance, the stub over the fixtures.
enum WallCards {
    static func service(for source: any WallDataSource) -> any WallCardsService {
        if let http = source as? HTTPWallDataSource {
            return HTTPWallCardsService(client: http.client)
        }
        return StubWallCardsService()
    }
}
