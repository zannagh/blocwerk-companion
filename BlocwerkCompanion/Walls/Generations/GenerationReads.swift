import Foundation

/// The generation reads for a source: HTTP for an instance, the stub over the fixtures.
enum GenerationReads {
    static func service(for source: any WallDataSource) -> any GenerationReadService {
        if let http = source.instanceSource {
            return HTTPGenerationReadService(client: http.client)
        }
        return StubGenerationReadService(source: source)
    }
}
