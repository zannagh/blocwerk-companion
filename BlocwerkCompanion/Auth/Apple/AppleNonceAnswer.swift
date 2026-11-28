import Foundation

/// `POST /api/device-link/apple/nonce` (no key needed).
struct AppleNonceAnswer: Decodable, Sendable {
    let nonce: String
}
