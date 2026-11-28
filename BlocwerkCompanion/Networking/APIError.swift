import Foundation

enum APIError: Error, Equatable {
    /// 401: the key is revoked, expired or unknown. The client has already signed out.
    case unauthorized
    case status(Int)
    /// 429: too many requests; `Retry-After` in seconds when the instance said.
    case rateLimited(retryAfter: Int?)
    case notHTTP
}
