import CryptoKit
import Foundation

/// A short code both the app and the instance's consent page derive from the PKCE challenge, so
/// the user can tell their own link request from one someone else started. The server computes
/// it the same way: SHA-256 of the challenge text, the first 4 bytes big-endian shifted right by
/// 2 (30 bits), six 5-bit groups from the top in Crockford base32, shown as `XXX-XXX`.
enum MatchCode {
    static let alphabet = Array("0123456789ABCDEFGHJKMNPQRSTVWXYZ")

    static func code(for challenge: String) -> String {
        let digest = Array(SHA256.hash(data: Data(challenge.utf8)))
        let value = digest.prefix(4).reduce(UInt32(0)) { ($0 << 8) | UInt32($1) } >> 2
        let characters = (0..<6).map { index in
            alphabet[Int((value >> (25 - 5 * UInt32(index))) & 31)]
        }
        return String(characters[0..<3]) + "-" + String(characters[3..<6])
    }
}
