import SafariServices
import SwiftUI

/// A web page of the instance in the in-app browser (Safari's cookies, so a guest's share link or a page the app does
/// not have natively opens as on the web).
struct WebPageSheet: UIViewControllerRepresentable {
    let url: URL

    func makeUIViewController(context: Context) -> SFSafariViewController {
        let controller = SFSafariViewController(url: url)
        controller.preferredControlTintColor = UIColor(.bwAccent)
        return controller
    }

    func updateUIViewController(_ controller: SFSafariViewController, context: Context) {}
}
