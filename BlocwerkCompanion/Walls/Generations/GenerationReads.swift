import Foundation

/// The generation reads for a source: HTTP for an instance, the stub over the fixtures.
enum GenerationReads {
    static func service(for source: any WallDataSource) -> any GenerationReadService {
        if let http = source.instanceSource {
            return HTTPGenerationReadService(client: http.client)
        }
        return StubGenerationReadService(source: source)
    }

    /// The service for a reader who may ask: none without a source, and none for a read-only reader (a share link,
    /// the demo wall), who has no device key, so the reads are not tried.
    static func service(forReader source: (any WallDataSource)?) -> (any GenerationReadService)? {
        guard let source, !source.isReadOnly else {
            return nil
        }
        return service(for: source)
    }
}
