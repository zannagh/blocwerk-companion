import Foundation

/// The boulder page's state: loading, shown, or why not.
enum BoulderViewState: Equatable {
    case loading
    case loaded
    case failed(String)
}
