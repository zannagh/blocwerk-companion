import Foundation
import Observation

/// The rows of one list that swipe to delete: at most one shows its bin, and a scroll or a tap elsewhere in the list
/// closes it (`swipeRowGroup()`).
@MainActor
@Observable
final class SwipeRowGroup {
    private(set) var openRow: UUID?

    func opened(_ row: UUID) {
        openRow = row
    }

    func closed(_ row: UUID) {
        if openRow == row {
            openRow = nil
        }
    }

    func closeAll() {
        openRow = nil
    }
}
