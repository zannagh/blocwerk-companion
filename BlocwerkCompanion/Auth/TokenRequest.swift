import Foundation

/// The body of `POST /api/device-link/token`.
struct TokenRequest: Encodable, Sendable {
    let code: String
    let codeVerifier: String
    let device: String

    enum CodingKeys: String, CodingKey {
        case code
        case codeVerifier = "code_verifier"
        case device
    }
}
