import Foundation

/// The page a tapped notification opens: the server sends `url` (a path such as `/walls/{w}/boulders/{b}`) and
/// `instance` (the address this app registered with). Only an https instance this app knows is used; without one, the
/// active instance. Nil when there is nothing to open.
enum NotificationTap {
    static func url(path: String?, instance: String?, active: URL?, known: [URL]) -> URL? {
        guard let path, path.hasPrefix("/"), !path.hasPrefix("//") else {
            return nil
        }
        guard let base = knownInstance(instance, in: known) ?? active else {
            return nil
        }
        return APIClient.url(for: path, on: base)
    }

    private static func knownInstance(_ text: String?, in known: [URL]) -> URL? {
        guard let text, let url = URL(string: text), url.scheme == "https", let origin = AppLink.origin(of: url) else {
            return nil
        }
        return known.first { AppLink.origin(of: $0) == origin }
    }
}
