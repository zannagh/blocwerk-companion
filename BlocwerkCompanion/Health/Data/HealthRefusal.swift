import Foundation

/// The body of a 409 from the Health time route.
struct HealthRefusal: Decodable, Sendable {
    let reason: String
}
