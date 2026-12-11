import Foundation

/// Finds an instance's demo wall with no credential at all (`GET /api/v1/demo`; the server's `docs/companion-api.md`,
/// "Demo wall"). The route answers the same to every caller and is limited per address.
struct DemoAPI: Sendable {
    static let path = "/api/v1/demo"

    let client: APIClient

    init(instance: URL, session: URLSession? = nil) {
        client = APIClient(
            baseURL: instance, authorizer: AnonymousAuthorizer(), session: session ?? ShareTokenWallDataSource.session)
    }

    /// The demo wall; nil when the instance has none (404). Throws `APIError` for other statuses (429 included) and
    /// `URLError` when the instance cannot be reached.
    func demoWall() async throws -> DemoWall? {
        do {
            let (data, _) = try await client.checkedResponse(Self.path, method: "GET")
            return try DocumentDecoder.decode(DemoWall.self, from: data)
        } catch APIError.status(404) {
            return nil
        }
    }
}
