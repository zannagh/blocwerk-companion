import Foundation

/// The seam where sign-in plugs in once the auth design exists.
protocol RequestAuthorizing: Sendable {
    func authorize(_ request: URLRequest) async throws -> URLRequest
}
