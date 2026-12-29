import Foundation

/// Undoing a merge or split of training labels; the stamp comes only with one that was undone.
struct TrainingToolUndo: Decodable, Equatable, Sendable {
    let reverted: Bool
    let error: String?
    let stamp: Int?
}
