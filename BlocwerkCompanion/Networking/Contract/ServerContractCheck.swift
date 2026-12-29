import Foundation

/// Asks an instance what it serves, with no credential: the route answers everyone, a too old app included.
struct ServerContractCheck: Sendable {
    static let path = "api/v1/info"

    var app = AppContract.version
    var session: URLSession = VisitAPI.plainSession(requestTimeout: 12)

    /// Nil when there is no saying (offline, a failing instance). An instance without the route predates the contract.
    func standing(of instance: URL) async -> ContractStanding? {
        let client = APIClient(baseURL: instance, session: session)
        guard let (data, http) = try? await client.response(Self.path, method: "GET") else {
            return nil
        }
        if http.statusCode == 404 {
            return .serverOlder
        }
        guard http.statusCode == 200, let served = try? JSONDecoder().decode(ServedContract.self, from: data) else {
            return nil
        }
        return .of(app: app, served: served)
    }
}
