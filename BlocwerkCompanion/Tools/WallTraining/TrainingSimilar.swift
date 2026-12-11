import Foundation

/// Another project of the owner whose photo looks the same.
struct TrainingSimilar: Codable, Hashable, Identifiable, Sendable {
    let id: UUID
    let title: String
}
