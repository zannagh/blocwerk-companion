import Foundation

/// Sends a personal API key the way the instance expects it: `Authorization: Bearer bwk_…`.
struct BearerAuthorizer: RequestAuthorizing {
    let key: String

    func authorize(_ request: URLRequest) async throws -> URLRequest {
        var request = request
        request.setValue("Bearer \(key)", forHTTPHeaderField: "Authorization")
        return request
    }
}
