import Foundation

/// One training project in the owner's list.
struct TrainingItem: Codable, Hashable, Identifiable, Sendable {
    let id: UUID
    let title: String
    /// `Draft`, `Confirmed` or `Withdrawn`.
    let state: String
    /// `Pending`, `Running`, `Done` or `Failed`.
    let detection: String
    let createdAt: Date
    let storedBytes: Int64
}
