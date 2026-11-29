import Foundation

/// Why a boulder action did not happen.
enum BoulderActionError: Error, Equatable, LocalizedError {
    /// The instance said no, in its own words.
    case refused(String)
    /// The proposal changed meanwhile (409 on accept): reload it and show the new one.
    case changed(String)
    case notAvailable
    case offline

    var errorDescription: String? {
        switch self {
        case .refused(let message), .changed(let message): message
        case .notAvailable: "This instance does not do this from the app yet."
        case .offline: "This needs a connection to the instance."
        }
    }
}
