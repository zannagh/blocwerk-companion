import Foundation

/// The upload's answer: the new project.
struct TrainingCreated: Codable, Hashable, Sendable {
    let id: UUID
}
