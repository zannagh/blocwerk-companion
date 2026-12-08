import Foundation

/// Signs with the key this device holds for one instance, read when the first request goes out; without one it sends
/// the request as it is. A 401 here signs nothing out: it is not the active instance's client.
struct StoredKeyAuthorizer: RequestAuthorizing {
    let load: @Sendable () async -> String?

    func authorize(_ request: URLRequest) async throws -> URLRequest {
        guard let key = await load() else {
            return request
        }
        return try await BearerAuthorizer(key: key).authorize(request)
    }
}
