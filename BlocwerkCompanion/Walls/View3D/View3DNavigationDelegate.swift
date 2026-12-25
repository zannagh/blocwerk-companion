import WebKit

/// Keeps the 3D web view on its viewer (`View3DNavigationPolicy`) and reports when the page fails to load.
@MainActor
final class View3DNavigationDelegate: NSObject, WKNavigationDelegate {
    var policy: View3DNavigationPolicy
    var onFailure: (String) -> Void
    private var address: NSKeyValueObservation?

    init(policy: View3DNavigationPolicy, onFailure: @escaping (String) -> Void) {
        self.policy = policy
        self.onFailure = onFailure
    }

    /// The site changes pages by script, and no navigation is asked about then: only the web view's address tells. One
    /// that leaves the viewer ends the view.
    func watchAddress(of view: WKWebView) {
        address = view.observe(\.url, options: [.new]) { [weak self] view, _ in
            MainActor.assumeIsolated {
                self?.check(view)
            }
        }
    }

    private func check(_ view: WKWebView) {
        // Blank before the first page.
        guard let url = view.url, url.scheme != "about", !policy.allows(url) else {
            return
        }
        address = nil
        view.stopLoading()
        onFailure("The page left the 3D view, so it was closed. Try again to open it anew.")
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
