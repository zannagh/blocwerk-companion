import Foundation

/// One of a gym's own grades as the votes name it.
struct GradeLevelName: Codable, Hashable, Sendable {
    let id: UUID
    let name: String
}
