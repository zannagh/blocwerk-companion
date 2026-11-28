import Foundation

/// A boulder's wall-wide counts.
struct BouldersDocumentStats: Codable, Hashable, Sendable {
    let ascents: Int
    let ratingCount: Int
    let ratingAverage: Double?
}
