import Foundation

/// The invite inside what someone pasted or opened: `https://host/join/{token}`, `blocwerk-companion://join/{token}`
/// or the bare token.
enum InviteLinkParser {
    static func parse(_ text: String) -> InviteLink? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            return nil
        }
        if let url = URL(string: trimmed), url.scheme != nil {
            return parse(url)
        }
        return isToken(trimmed) ? InviteLink(token: trimmed, host: nil) : nil
    }

    static func parse(_ url: URL) -> InviteLink? {
        let parts = url.pathComponents.filter { $0 != "/" }
        if url.scheme == "blocwerk-companion" {
            guard url.host() == "join", let token = parts.first, isToken(token) else {
                return nil
            }
            return InviteLink(token: token, host: nil)
        }
        guard url.scheme == "https", let host = url.host()?.lowercased(),
              let index = parts.firstIndex(of: "join"), parts.indices.contains(index + 1), isToken(parts[index + 1])
        else {
            return nil
        }
        return InviteLink(token: parts[index + 1], host: host)
    }

    /// ASCII letters, digits, `-` and `_` only: a look-alike letter from another script is not a token.
    private static func isToken(_ text: String) -> Bool {
        text.count >= 8 && text.count <= 200
            && text.allSatisfy { $0.isASCII && ($0.isLetter || $0.isNumber || $0 == "-" || $0 == "_") }
    }
}
