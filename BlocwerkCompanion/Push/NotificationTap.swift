import Foundation

/// The page a tapped notification opens: the server sends `url` (a path such as `/walls/{w}/boulders/{b}`) and
/// `instance` (the address this app registered with). A named instance must be an https one this app knows, else
/// nothing opens; without one, the active instance. Nil when there is nothing to open.
enum NotificationTap {
    static func url(path: String?, instance: String?, active: URL?, known: [URL]) -> URL? {
        guard let path, path.hasPrefix("/"), !path.hasPrefix("//") else {
            return nil
        }
        guard let base = base(for: instance, active: active, known: known) else {
            return nil
        }
        return APIClient.url(for: path, on: base)
    }

    private static func base(for text: String?, active: URL?, known: [URL]) -> URL? {
        guard let text, !text.isEmpty else {
            return active
        }
        guard let url = URL(string: text), url.scheme == "https", let origin = AppLink.origin(of: url) else {
            return nil
        }
        return known.first { AppLink.origin(of: $0) == origin }
    }
}
