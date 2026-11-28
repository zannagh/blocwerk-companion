import Foundation

enum APIError: Error, Equatable {
    /// 401: the key is revoked, expired or unknown. The client has already signed out.
    case unauthorized
    case status(Int)
    /// 400 with a sentence of its own (`{ "message": … }`): the instance says why it refused, for example a display name
    /// with invisible characters.
    case rejected(message: String)
    /// 429: too many requests; `Retry-After` in seconds when the instance said.
    case rateLimited(retryAfter: Int?)
    case notHTTP
}
