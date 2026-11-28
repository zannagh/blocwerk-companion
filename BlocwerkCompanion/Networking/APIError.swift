import Foundation

enum APIError: Error, Equatable {
    /// 401: the key is revoked, expired or unknown. The client has already signed out.
    case unauthorized
    case status(Int)
    case notHTTP
}
