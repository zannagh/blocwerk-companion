import Foundation

/// A section with the boulders there now, or those that stood there before.
struct SectionBoulders: Codable, Equatable, Sendable {
    let id: UUID
    let name: String
    let isClosed: Bool
    let hasArchive: Bool
    /// The latest set first, those without a day last.
    let boulders: [SectionBoulder]
}
