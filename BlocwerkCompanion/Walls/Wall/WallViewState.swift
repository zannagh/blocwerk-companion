import Foundation

/// The wall page's state: loading, shown, or why not.
enum WallViewState: Equatable {
    case loading
    case loaded
    case failed(String)
}
