import Foundation

/// An instance's refusal of a write: `{ message, permanent }`.
struct UploadRefusal: Codable, Equatable, Sendable {
    let message: String?
    let permanent: Bool?
}
