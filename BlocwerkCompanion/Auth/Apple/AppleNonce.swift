import CryptoKit
import Foundation

/// Apple signs the hash of the nonce into the identity token; the instance checks it against the nonce it issued.
enum AppleNonce {
    /// Lowercase hex SHA-256, which is what `ASAuthorizationAppleIDRequest.nonce` takes.
    static func hashed(_ nonce: String) -> String {
        SHA256.hash(data: Data(nonce.utf8)).map { String(format: "%02x", $0) }.joined()
    }
}
