import CryptoKit
import Foundation

/// A PKCE verifier and its S256 challenge (RFC 7636). The verifier stays in the app; only the
/// challenge goes into the browser.
struct PKCE: Equatable, Sendable {
    let verifier: String
    let challenge: String

    static let method = "S256"

    init(verifier: String) {
        self.verifier = verifier
        challenge = Self.challenge(for: verifier)
    }

    /// A fresh pair: 32 random bytes give a 43-character verifier.
    static func generate() -> PKCE {
        PKCE(verifier: Base64URL.random(bytes: 32))
    }

    /// base64url(SHA-256(ASCII(verifier))).
    static func challenge(for verifier: String) -> String {
        Base64URL.encode(Data(SHA256.hash(data: Data(verifier.utf8))))
    }
}
