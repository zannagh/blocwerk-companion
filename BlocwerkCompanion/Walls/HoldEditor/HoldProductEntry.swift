import Foundation

/// One line of the picker's list: a manufacturer or a product.
struct HoldProductEntry: Equatable, Identifiable, Sendable {
    let id: UUID
    let name: String
}
