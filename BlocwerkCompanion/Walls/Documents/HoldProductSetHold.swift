import Foundation

/// One hold of the set a product is sold as (`1/12`, `A`, ...).
struct HoldProductSetHold: Codable, Hashable, Sendable, Identifiable {
    let id: UUID
    let name: String
}
