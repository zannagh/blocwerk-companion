import Foundation

/// Adds no credentials. Used until sign-in exists.
struct AnonymousAuthorizer: RequestAuthorizing {
    func authorize(_ request: URLRequest) async throws -> URLRequest {
        request
    }
}
