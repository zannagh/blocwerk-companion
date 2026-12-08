import Foundation

/// A boulder a deletion retired.
struct RetiredBoulder: Decodable, Equatable, Sendable {
    let id: UUID
    let name: String
}
