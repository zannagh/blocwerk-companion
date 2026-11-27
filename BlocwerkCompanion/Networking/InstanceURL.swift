import Foundation

enum InstanceURL {
    static let defaultText = "https://blocwerk.app"

    /// Normalises user input into an HTTPS base URL. A missing scheme means HTTPS. Plain HTTP,
    /// embedded credentials, queries and fragments are rejected.
    static func parse(_ text: String) -> URL? {
        var candidate = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if candidate.isEmpty || candidate.contains(where: \.isWhitespace) {
            return nil
        }
        if !candidate.contains("://") {
            candidate = "https://" + candidate
        }
        guard var parts = URLComponents(string: candidate),
              parts.scheme?.lowercased() == "https",
              let host = parts.host, !host.isEmpty,
              parts.user == nil, parts.password == nil,
              parts.query == nil, parts.fragment == nil
        else {
            return nil
        }
        parts.scheme = "https"
        while parts.path.hasSuffix("/") {
            parts.path.removeLast()
        }
        return parts.url
    }
}
