import Foundation

/// A panel cell of the wall's grid, as the linked-hold winner setting names it.
struct LinkedHoldCell: Codable, Hashable, Sendable {
    let col: Int
    let row: Int
}
