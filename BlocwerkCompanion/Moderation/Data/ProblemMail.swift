import Foundation

/// "Report a problem" without an account (the signed-out demo): a mail to the operator with the page's link. The demo
/// has no report route, so it stays free of writes.
enum ProblemMail {
    /// The operator's support address, as on the instance's /support page.
    static let address = "info@blocwerk.app"

    static func url(about page: URL?, what: String) -> URL? {
        var components = URLComponents()
        components.scheme = "mailto"
        components.path = address
        let link = page.map { "\n\n\($0.absoluteString)" } ?? ""
        components.queryItems = [
            URLQueryItem(name: "subject", value: "Report a problem: \(what)"),
            URLQueryItem(name: "body", value: "What is wrong with this \(what)?\(link)\n\nApp \(AppInfo.version) (\(AppInfo.build))"),
        ]
        return components.url
    }
}
