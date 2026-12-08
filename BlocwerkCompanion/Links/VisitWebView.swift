import SwiftUI
import WebKit

/// The wall as a guest sees it on the web, with the visit's cookie: its own non-persistent store (the cookie ends with
/// this screen; opening the link again resumes the visit with the same claim), no script bridge, no device key, and
/// nothing off the instance's origin.
struct VisitWebView: UIViewRepresentable {
    let origin: URL
    let wallId: UUID
    let cookies: [HTTPCookie]

    func makeCoordinator() -> VisitNavigationDelegate {
        VisitNavigationDelegate(origin: origin)
    }

    func makeUIView(context: Context) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        configuration.websiteDataStore = .nonPersistent()
        configuration.allowsInlineMediaPlayback = true
        let view = WKWebView(frame: .zero, configuration: configuration)
        view.navigationDelegate = context.coordinator
        view.allowsLinkPreview = false
        let store = configuration.websiteDataStore.httpCookieStore
        let page = origin.appending(path: "walls/\(WallPaths.id(wallId))")
        Task { @MainActor in
            for cookie in cookies {
                await store.setCookie(cookie)
            }
            view.load(URLRequest(url: page))
        }
        return view
    }

    func updateUIView(_ view: WKWebView, context: Context) {}
}
