import Foundation

/// How an instance refuses an Apple route: `{ message }` or `{ error: "invalid_grant" }`.
struct AppleRefusal: Decodable, Sendable {
    let message: String?
    let error: String?
}
