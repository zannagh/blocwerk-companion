import Foundation

/// The wall list's state: loading, the cards, or why there are none.
enum WallListState: Equatable {
    case loading
    case loaded([WallSummary])
    case failed(String)
}
