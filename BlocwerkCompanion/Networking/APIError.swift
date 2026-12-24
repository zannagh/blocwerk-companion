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

    /// The instance answered and did not do it; after any other error (no answer, a gateway's) it may have.
    static func isRefusal(_ error: any Error) -> Bool {
        switch error {
        case APIError.unauthorized, APIError.rejected, APIError.rateLimited: true
        case APIError.status(let code): code < 500
        default: false
        }
    }

    /// Refused for who asked or how often, whatever was sent: asking for something else now would not help.
    static func isAboutTheCaller(_ error: any Error) -> Bool {
        switch error {
        case APIError.unauthorized, APIError.rateLimited: true
        default: false
        }
    }
}
