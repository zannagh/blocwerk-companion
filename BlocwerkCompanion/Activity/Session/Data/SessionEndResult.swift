import Foundation

/// What came of ending the session another screen shows.
enum SessionEndResult: Equatable {
    case ended
    case failed(String)
    /// The bar knows of no session, or of another one: nothing was ended.
    case notShown
}
