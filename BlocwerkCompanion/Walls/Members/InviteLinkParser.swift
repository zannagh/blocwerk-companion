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
        // `/join/{token}` and nothing around it: no other path in front, no credentials in the address.
        guard url.scheme == "https", url.user() == nil, url.password() == nil, let host = AppLink.authority(of: url),
              parts.count == 2, parts[0] == "join", isToken(parts[1])
        else {
            return nil
        }
        return InviteLink(token: parts[1], host: host)
    }

    /// ASCII letters, digits, `-` and `_` only: a look-alike letter from another script is not a token.
    private static func isToken(_ text: String) -> Bool {
        text.count >= 8 && text.count <= 200
            && text.allSatisfy { $0.isASCII && ($0.isLetter || $0.isNumber || $0 == "-" || $0 == "_") }
    }
}
