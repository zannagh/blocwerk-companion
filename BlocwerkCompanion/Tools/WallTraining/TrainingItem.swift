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
    /// What became of it, what that leaves out and why the newest version was kept out, as keys the app words; nil
    /// from an instance before contract 1.7, which says only `state`.
    var stage: String? = nil
    var note: String? = nil
    var reason: String? = nil
}
