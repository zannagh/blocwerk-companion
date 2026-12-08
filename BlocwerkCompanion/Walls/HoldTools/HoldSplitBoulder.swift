import Foundation

/// A boulder on a hold that is cut.
struct HoldSplitBoulder: Decodable, Equatable, Identifiable, Sendable {
    let id: UUID
    let name: String
    let isHistoric: Bool
}
