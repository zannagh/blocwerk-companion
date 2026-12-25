import SwiftUI
import WebKit

/// The instance's 3D viewer in a web view of its own: no shared cookies or storage (a non-persistent store), no
/// script bridge to the app, no device key (it loads the signed viewer URL as it is), and no way off the viewer.
struct View3DWebView: UIViewRepresentable {
    let session: View3DSession
    let wallId: UUID
    let onFailure: (String) -> Void

    func makeCoordinator() -> View3DNavigationDelegate {
        View3DNavigationDelegate(policy: policy, onFailure: onFailure)
    }

    func makeUIView(context: Context) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        configuration.websiteDataStore = .nonPersistent()
        configuration.allowsInlineMediaPlayback = true
        let view = WKWebView(frame: .zero, configuration: configuration)
        view.navigationDelegate = context.coordinator
        context.coordinator.watchAddress(of: view)
        view.allowsLinkPreview = false
        view.isOpaque = false
        view.backgroundColor = .clear
        view.load(Self.request(for: session))
        return view
    }

    func updateUIView(_ view: WKWebView, context: Context) {
        context.coordinator.onFailure = onFailure
        guard context.coordinator.policy != policy else {
            return
        }
        context.coordinator.policy = policy
        view.load(Self.request(for: session))
    }

    private var policy: View3DNavigationPolicy {
        View3DNavigationPolicy(viewer: session.url, wallId: wallId)
    }

    /// The viewer URL and nothing else: no Authorization header. Cookies live only in the web view's own
    /// non-persistent store, so whatever the viewer sets ends with this screen.
    static func request(for session: View3DSession) -> URLRequest {
        URLRequest(url: session.url)
    }
}
