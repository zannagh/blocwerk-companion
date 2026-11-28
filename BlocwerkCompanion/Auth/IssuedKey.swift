import Foundation

/// `POST /api/device-link/token`: the new personal API key, shown exactly once.
struct IssuedKey: Decodable, Sendable {
    let token: String
    let keyId: UUID
    let name: String
}
