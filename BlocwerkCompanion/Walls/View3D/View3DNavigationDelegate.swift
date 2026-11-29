import WebKit

/// Keeps the 3D web view on its viewer (`View3DNavigationPolicy`) and reports when the page fails to load.
@MainActor
final class View3DNavigationDelegate: NSObject, WKNavigationDelegate {
    var policy: View3DNavigationPolicy
    var onFailure: (String) -> Void

    init(policy: View3DNavigationPolicy, onFailure: @escaping (String) -> Void) {
        self.policy = policy
        self.onFailure = onFailure
    }

    func webView(
        _ webView: WKWebView, decidePolicyFor action: WKNavigationAction
    ) async -> WKNavigationActionPolicy {
        guard let url = action.request.url else {
            return .cancel
        }
        // Subframes inside the page (none today) follow the same rule as the page.
        return policy.allows(url) ? .allow : .cancel
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: any Error) {
        report(error)
    }

    func webView(
        _ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: any Error
    ) {
        report(error)
    }

    private func report(_ error: any Error) {
        // A navigation the policy cancelled ends here as "frame load interrupted"; that is not a failure.
        if (error as NSError).code == NSURLErrorCancelled || (error as NSError).code == 102 {
            return
        }
        onFailure("The 3D view could not be loaded. Check the connection and try again.")
    }
}
