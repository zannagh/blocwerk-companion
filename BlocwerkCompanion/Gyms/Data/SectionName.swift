import Foundation

/// A section of a gym by id and name: a closed one, or the one just added.
struct SectionName: Codable, Hashable, Identifiable, Sendable {
    let id: UUID
    let name: String
}
