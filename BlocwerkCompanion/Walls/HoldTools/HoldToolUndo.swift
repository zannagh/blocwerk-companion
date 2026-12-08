import Foundation

/// Undoing a merge or split: whether it was undone, and why not.
struct HoldToolUndo: Decodable, Equatable, Sendable {
    let reverted: Bool
    let error: String?
}
