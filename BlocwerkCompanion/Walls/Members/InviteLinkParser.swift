import Foundation

/// The invite token inside what someone pasted or opened: `https://host/join/{token}`,
/// `blocwerk-companion://join/{token}` or the bare token.
enum InviteLinkParser {
    static func token(from text: String) -> String? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            return nil
        }
        if let url = URL(string: trimmed), url.scheme != nil {
            return token(in: url)
        }
        return isToken(trimmed) ? trimmed : nil
    }

    static func token(in url: URL) -> String? {
        let parts = url.pathComponents.filter { $0 != "/" }
        let candidate: String?
        if url.scheme == "blocwerk-companion" {
            candidate = url.host() == "join" ? parts.first : nil
        } else if let index = parts.firstIndex(of: "join"), parts.indices.contains(index + 1) {
            candidate = parts[index + 1]
        } else {
            candidate = nil
        }
        return candidate.flatMap { isToken($0) ? $0 : nil }
    }

    private static func isToken(_ text: String) -> Bool {
        text.count >= 8 && text.count <= 200
            && text.allSatisfy { $0.isLetter || $0.isNumber || $0 == "-" || $0 == "_" }
    }
}
