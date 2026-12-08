import Foundation

/// Signs with the key this device holds for one instance, read when each request goes out; without one it sends the
/// request as it is, and a failed read fails the request (it never falls back to no key). A 401 here signs nothing
/// out: it is not the active instance's client.
struct StoredKeyAuthorizer: RequestAuthorizing {
    let load: @Sendable () async throws -> String?

    func authorize(_ request: URLRequest) async throws -> URLRequest {
        guard let key = try await load() else {
            return request
        }
        return try await BearerAuthorizer(key: key).authorize(request)
    }
}
