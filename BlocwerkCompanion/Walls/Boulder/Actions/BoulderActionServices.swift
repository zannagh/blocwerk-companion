import Foundation

/// One boulder action service per source: HTTP for an instance, the stub over the fixtures (kept, so a proposal
/// survives moving between pages).
@MainActor
enum BoulderActionServices {
    private static var shelf = ServiceShelf<any BoulderActionService>()

    static func service(for source: any WallDataSource) -> any BoulderActionService {
        shelf.service(for: source) {
            if let http = source.instanceSource {
                HTTPBoulderActionService(client: http.client)
            } else {
                StubBoulderActionService()
            }
        }
    }
}
