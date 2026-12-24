import Foundation

/// How sending a session's sets so far went.
enum TrainingSendOutcome {
    case saved
    /// The instance is older than the route: the session is sent whole at the end.
    case noRoute
    case failed(any Error)
}
