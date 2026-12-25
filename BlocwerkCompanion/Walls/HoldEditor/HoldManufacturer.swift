import Foundation

/// A maker of products. They can be merged at any time, so their ids are not kept.
struct HoldManufacturer: Decodable, Equatable, Identifiable, Sendable {
    let id: UUID
    let name: String
}
