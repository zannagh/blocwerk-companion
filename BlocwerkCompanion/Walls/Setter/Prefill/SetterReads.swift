import Foundation

/// The setter reads for a source: HTTP for an instance, the stub over the fixtures.
enum SetterReads {
    static func service(for source: any WallDataSource) -> any SetterReadService {
        if let http = source as? HTTPWallDataSource {
            return HTTPSetterReadService(client: http.client)
        }
        return StubSetterReadService(source: source)
    }
}
