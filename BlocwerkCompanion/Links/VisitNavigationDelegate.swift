import Foundation
import WebKit

/// Keeps the guest's web view on the instance: same scheme, host and port only.
final class VisitNavigationDelegate: NSObject, WKNavigationDelegate {
    let origin: URL

    init(origin: URL) {
        self.origin = origin
    }

    func webView(
        _ webView: WKWebView, decidePolicyFor action: WKNavigationAction
    ) async -> WKNavigationActionPolicy {
        guard let url = action.request.url else {
            return .cancel
        }
        return Self.allows(url, origin: origin) ? .allow : .cancel
    }

    static func allows(_ url: URL, origin: URL) -> Bool {
        url.scheme == "https" && url.host() == origin.host() && url.port == origin.port
    }
}
