import CryptoKit
import Foundation

/// The claim this device made on each visitor link, so opening the link again (or retrying the start) gets the same
/// visit. Kept under the token's hash, never the token.
struct VisitClaims {
    var defaults: UserDefaults = .standard

    func claim(for token: String) -> UUID {
        let key = Self.key(for: token)
        if let stored = defaults.string(forKey: key).flatMap(UUID.init(uuidString:)) {
            return stored
        }
        let made = UUID()
        defaults.set(made.uuidString, forKey: key)
        return made
    }

    static func key(for token: String) -> String {
        "visitClaim-" + SHA256.hash(data: Data(token.utf8)).prefix(16).map { String(format: "%02x", $0) }.joined()
    }
}
