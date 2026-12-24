import Foundation

/// A section boulder's stars, the reader's own among them.
struct SectionBoulderRating: Codable, Equatable, Sendable {
    let average: Double?
    let count: Int
    let mine: Int?
}
