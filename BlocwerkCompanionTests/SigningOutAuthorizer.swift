import Foundation
@testable import Blocwerk

/// Signs a request, but the reader signs out in the middle of it.
struct SigningOutAuthorizer: RequestAuthorizing {
    let signOut: @MainActor @Sendable () -> Void

    func authorize(_ request: URLRequest) async throws -> URLRequest {
        await signOut()
        return request
    }
}
