import Foundation

/// The per-task delegate of a foreground file send: reports the bytes sent so far and refuses a redirect to another
/// origin, so the key never leaves the instance.
final class ScanSendDelegate: NSObject, URLSessionTaskDelegate, Sendable {
    private let progress: @Sendable (Int64) -> Void
    private let redirects = SameOriginRedirects()

    init(progress: @escaping @Sendable (Int64) -> Void) {
        self.progress = progress
    }

    func urlSession(
        _ session: URLSession, task: URLSessionTask, didSendBodyData bytesSent: Int64, totalBytesSent: Int64,
        totalBytesExpectedToSend: Int64
    ) {
        progress(totalBytesSent)
    }

    func urlSession(
        _ session: URLSession, task: URLSessionTask, willPerformHTTPRedirection response: HTTPURLResponse,
        newRequest request: URLRequest, completionHandler: @escaping @Sendable (URLRequest?) -> Void
    ) {
        redirects.urlSession(session, task: task, willPerformHTTPRedirection: response, newRequest: request, completionHandler: completionHandler)
    }
}
