import Foundation

/// Asks an instance what it serves, with no credential: the route answers everyone, a too old app included.
struct ServerContractCheck: Sendable {
    static let path = "api/v1/info"

    var app = AppContract.version
    var session: URLSession = VisitAPI.plainSession(requestTimeout: 12)

    /// Nil when there is no saying: offline, a failing instance, or one that states no version (no such route).
    func served(by instance: URL) async -> ServedContract? {
        let client = APIClient(baseURL: instance, session: session)
        guard let (data, http) = try? await client.response(Self.path, method: "GET") else {
            return nil
        }
        guard http.statusCode == 200 else {
            return nil
        }
        return try? JSONDecoder().decode(ServedContract.self, from: data)
    }

    func standing(of instance: URL) async -> ContractStanding? {
        await served(by: instance).map { .of(app: app, served: $0) }
    }
}
