import Foundation

/// Follows a redirect only to the same scheme, host and port. Anything else (another host, or HTTPS to HTTP) is
/// refused, so the request's API key never travels anywhere but the instance it was meant for; the client then
/// sees the redirect as an error status.
final class SameOriginRedirects: NSObject, URLSessionTaskDelegate, Sendable {
    private let enabled: Bool

    init(enabled: Bool = true) {
        self.enabled = enabled
    }

    func urlSession(
        _ session: URLSession, task: URLSessionTask, willPerformHTTPRedirection response: HTTPURLResponse,
        newRequest request: URLRequest, completionHandler: @escaping @Sendable (URLRequest?) -> Void
    ) {
        let origin = task.originalRequest?.url ?? response.url
        completionHandler(enabled && Self.allows(from: origin, to: request.url) ? request : nil)
    }

    static func allows(from origin: URL?, to target: URL?) -> Bool {
        guard let origin, let target else {
            return false
        }
        return origin.scheme?.lowercased() == target.scheme?.lowercased()
            && origin.host()?.lowercased() == target.host()?.lowercased()
            && origin.port == target.port
    }
}
